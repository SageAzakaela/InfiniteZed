package azasgenerator;
import java.util.*;

/** Immutable, portable world drawing. Indexed by 128-tile bins, not replayed per tick. */
public final class Design {
    public static final int MAX_LENGTH=32768, MAX_EDITS=256, MAX_HEIGHT=64;
    public record Mark(char kind,int type,int radius,int strength,int variation,int pool,int extra,int[] xy,int x0,int y0,int x1,int y1) {
        public boolean near(int x,int y,int pad){return x>=x0-pad&&y>=y0-pad&&x<=x1+pad&&y<=y1+pad;}
        public float distance(float x,float y){float best=Float.MAX_VALUE;for(int i=2;i<xy.length;i+=2)best=Math.min(best,lineDistance(x,y,xy[i-2],xy[i-1],xy[i],xy[i+1]));return best;}
        public boolean inside(float x,float y){boolean in=false;for(int i=0,j=xy.length-2;i<xy.length;j=i,i+=2)if((xy[i+1]>y)!=(xy[j+1]>y)&&x<(float)(xy[j]-xy[i])*(y-xy[i+1])/(xy[j+1]-xy[i+1])+xy[i])in=!in;return in;}
    }
    // A: endpoints / rectangle bounds. B: radius, target, strength, variation.
    // Negative radius denotes a rectangular foundation; negative strength a water plateau.
    public record Lift(float[] a,float[] b){}
    public final List<Mark> marks;public final List<Lift> lifts;
    private final Map<Long,List<Mark>> bins;
    private final int extraVariation;
    public final String encoded;
    public Design(Rules rules){this(join(rules),rules.integer("DesignVariation",0,0,100),rules.num("Water",.25f,0,.65f));}
    public static String join(Rules r){StringBuilder b=new StringBuilder();for(int i=1;i<=8;i++)b.append(r.text("Design"+i,""));return b.toString();}
    public Design(String encoded,int variation,float water){
        if(encoded==null||encoded.length()>MAX_LENGTH)throw new IllegalArgumentException("Drawing exceeds 32 KB. Simplify strokes or save another preset.");
        this.encoded=encoded;extraVariation=variation;List<Mark> out=new ArrayList<>();List<Lift> heights=new ArrayList<>();Map<Long,List<Mark>> index=new HashMap<>();
        if(!encoded.isBlank())for(String line:encoded.split(";")){
            if(out.size()>=MAX_EDITS)throw new IllegalArgumentException("Drawing limit: 256 edits. Undo or remove an edit first.");
            String[] s=line.split(",",-1);if(s.length<11||s.length>71||(s.length-7)%2!=0||s[0].length()!=1||"ghvrdbl".indexOf(s[0])<0)throw new IllegalArgumentException("Invalid drawing record");
            int[] n=new int[s.length-1];for(int i=1;i<s.length;i++){try{n[i-1]=Integer.parseInt(s[i]);}catch(NumberFormatException e){throw new IllegalArgumentException("Drawing values must be whole numbers");}}
            char kind=s[0].charAt(0);int type=n[0],radius=n[1],strength=n[2],var=n[3],pool=n[4],extra=n[5];
            if(radius<1||radius>128||strength<0||strength>100||var<0||var>100||pool<0||pool>255||extra<0||extra>100)throw new IllegalArgumentException("Drawing brush value outside range");
            int max=switch(kind){case 'g','v'->6;case 'h'->100;case 'r','l'->3;case 'd'->8;default->2;};
            if(type<0||type>max)throw new IllegalArgumentException("Unknown drawing material");
            int[] xy=Arrays.copyOfRange(n,6,n.length);int x0=64255,y0=64255,x1=0,y1=0;
            for(int i=0;i<xy.length;i+=2){if(xy[i]<1||xy[i+1]<1||xy[i]>64254||xy[i+1]>64254)throw new IllegalArgumentException("Keep drawings within map bounds");x0=Math.min(x0,xy[i]);y0=Math.min(y0,xy[i+1]);x1=Math.max(x1,xy[i]);y1=Math.max(y1,xy[i+1]);}
            if(x1-x0>2048||y1-y0>2048)throw new IllegalArgumentException("Use shorter strokes (at most 2048 tiles across)");
            Mark m=new Mark(kind,type,radius,strength,var,pool,extra,xy,x0,y0,x1,y1);
            if(kind=='l'){
                if(radius<4||radius>16||x1-x0<6||y1-y0<6||x1-x0>64||y1-y0>64)throw new IllegalArgumentException("Lots must be 6-64 tiles wide/deep; rooms 4-16 tiles");
                polygon(m);
                if(out.stream().filter(a->a.kind=='l').count()>=24)throw new IllegalArgumentException("Drawing limit: 24 custom buildings");
                for(Mark other:out)if(other.kind=='l'&&m.x0-3<=other.x1&&m.x1+3>=other.x0&&m.y0-3<=other.y1&&m.y1+3>=other.y0)throw new IllegalArgumentException("Leave at least three tiles between building bounds");
                heights.add(new Lift(new float[]{x0,y0,x1,y1},new float[]{-8,extra/100f,1,0}));
            } else if(kind=='b'){
                if(x1-x0+y1-y0>512)throw new IllegalArgumentException("Draw barriers in sections up to 512 tiles");
                for(int i=2;i<xy.length;i+=2)if(xy[i]!=xy[i-2]&&xy[i+1]!=xy[i-1])throw new IllegalArgumentException("Barrier segments must be horizontal or vertical");
            }
            if(kind=='h'||kind=='g'&&type==0&&strength>0)for(int i=2;i<xy.length;i+=2)heights.add(new Lift(new float[]{xy[i-2],xy[i-1],xy[i],xy[i+1]},new float[]{radius,kind=='h'?type/100f:water,kind=='h'?strength/100f:-1,kind=='h'?Math.min(100,var+variation)/100f:0}));
            if(heights.size()>MAX_HEIGHT)throw new IllegalArgumentException("Drawing limit: 64 height/water segments and foundations. Simplify a stroke first.");
            out.add(m);
            int pad=kind=='l'?8:radius+2;
            for(int by=(y0-pad)>>7;by<=(y1+pad)>>7;by++)for(int bx=(x0-pad)>>7;bx<=(x1+pad)>>7;bx++)index.computeIfAbsent(Catalog.key(bx,by),k->new ArrayList<>()).add(m);
        }
        heights.sort(java.util.Comparator.comparingInt(a->a.b()[0]<0?1:0));
        marks=List.copyOf(out);lifts=List.copyOf(heights);Map<Long,List<Mark>> frozen=new HashMap<>();index.forEach((k,v)->frozen.put(k,List.copyOf(v)));bins=Map.copyOf(frozen);
    }
    public List<Mark> at(int x,int y){return bins.getOrDefault(Catalog.key(x>>7,y>>7),List.of());}
    public int material(char kind,int x,int y,int fallback,Terrain t){
        int result=fallback;
        for(Mark m:at(x,y))if(m.kind==kind&&m.near(x,y,m.radius)){
            float distance=m.distance(x+.5f,y+.5f),variation=Math.min(100,m.variation+extraVariation)/100f;
            float edge=(t.noise(x/13f,y/13f,4701)-.5f)*m.radius*.45f*variation;
            float coverage=m.strength/100f*(1-variation*.45f)*(1-Terrain.smooth(m.radius*.75f,m.radius,distance+edge));
            if(kind=='g'&&m.type==0){if(m.strength>0&&distance<=m.radius*(float)Math.sqrt(m.strength/100f))result=0;} // all water corners are on the plateau
            else if(t.lattice(x,y,4702)<coverage)result=m.type;
        }
        return result;
    }
    public boolean cleared(int x,int y){for(Mark m:at(x,y))if(m.kind=='l'&&m.near(x,y,3)||m.kind=='b'&&m.distance(x+.5f,y+.5f)<1.7f)return true;return false;}
    public int roadType(int x,int y){int result=-1;for(Mark m:at(x,y))if(m.kind=='r'&&m.strength>0&&m.distance(x+.5f,y+.5f)<=m.radius*(float)Math.sqrt(m.strength/100f))result=m.type;return result;}
    public float roadDistance(float x,float y){if(marks.isEmpty())return Float.POSITIVE_INFINITY;float result=Float.POSITIVE_INFINITY;
        // Preserve global stroke order across bin boundaries, including erasure.
        for(Mark m:marks)if(m.kind=='r'&&m.strength>0&&m.near((int)x,(int)y,m.radius+32)){float d=m.distance(x,y)-m.radius*(float)Math.sqrt(m.strength/100f);
            if(m.type==0&&d<=0)result=Float.POSITIVE_INFINITY;else if(m.type>0)result=Math.min(result,Math.max(0,d));}
        return result;
    }
    public float height(float x,float y,float base,Terrain t){float h=base;
        for(Lift lift:lifts){float[] a=lift.a,b=lift.b;float pad=Math.abs(b[0])+10;
            if(t instanceof Landscape l&&l.localTerrain&&b[2]<0)continue;
            if(x<Math.min(a[0],a[2])-pad||x>Math.max(a[0],a[2])+pad||y<Math.min(a[1],a[3])-pad||y>Math.max(a[1],a[3])+pad)continue;
            float distance=b[0]<0?Math.max(Math.max(a[0]-x,x-a[2]),Math.max(a[1]-y,y-a[3])):lineDistance(x,y,a[0],a[1],a[2],a[3]);
            float weight=b[0]<0?1-Terrain.smooth(0,-b[0],Math.max(0,distance)):b[2]<0?1-Terrain.smooth(b[0]+2,b[0]+10,distance):1-Terrain.smooth(b[0]*.4f,b[0],distance);
            if(weight<=0)continue;
            float target=Math.max(0,Math.min(1,b[1]+(t.noise(x/17f,y/17f,4721)-.5f)*.16f*b[3]));
            h+=(target-h)*weight*Math.abs(b[2]);
        }return h;
    }
    public List<Catalog.Tile> barriers(int x,int y){List<Catalog.Tile> result=new ArrayList<>();Set<String> edges=new HashSet<>();
        for(Mark m:at(x,y))if(m.kind=='b')for(int i=2;i<m.xy.length;i+=2){int ax=m.xy[i-2],ay=m.xy[i-1],bx=m.xy[i],by=m.xy[i+1];boolean north=ay==by;
            if(north?y==ay&&x>=Math.min(ax,bx)&&x<Math.max(ax,bx):x==ax&&y>=Math.min(ay,by)&&y<Math.max(ay,by)){
                String face=north?"n":"w";if(edges.add(face))result.add(new Catalog.Tile(0,Town.structure(new String[]{"log","plank","fence"}[m.type],north?0:1),"wall"));
            }
        }return result;
    }
    public static float lineDistance(float x,float y,float ax,float ay,float bx,float by){float dx=bx-ax,dy=by-ay,den=dx*dx+dy*dy,f=den==0?0:Math.max(0,Math.min(1,((x-ax)*dx+(y-ay)*dy)/den));return (float)Math.hypot(x-ax-f*dx,y-ay-f*dy);}
    private static void polygon(Mark m){int[] a=m.xy;if(a.length<8)throw new IllegalArgumentException("A lot needs at least four corners");
        for(int i=0;i<a.length;i+=2){int j=(i+2)%a.length;if(a[i]==a[j]&&a[i+1]==a[j+1]||a[i]!=a[j]&&a[i+1]!=a[j+1])throw new IllegalArgumentException("Close the lot with horizontal and vertical edges");
            for(int k=i+4;k<a.length;k+=2){int l=(k+2)%a.length;if(l==i)continue;
                if(Math.max(Math.min(a[i],a[j]),Math.min(a[k],a[l]))<=Math.min(Math.max(a[i],a[j]),Math.max(a[k],a[l]))&&Math.max(Math.min(a[i+1],a[j+1]),Math.min(a[k+1],a[l+1]))<=Math.min(Math.max(a[i+1],a[j+1]),Math.max(a[k+1],a[l+1])))throw new IllegalArgumentException("A lot outline cannot cross or touch itself");
            }
        }
        int area=0;for(int y=m.y0;y<m.y1;y++)for(int x=m.x0;x<m.x1;x++)if(m.inside(x+.5f,y+.5f))area++;
        if(area<36)throw new IllegalArgumentException("Lot needs at least 36 interior tiles");
    }
}
