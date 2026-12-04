package azasgenerator;
import java.util.*;

/** Small, locally surveyed basins. Each body owns one plane, never a global datum.
 * Steep parts outside the shallow cut budget remain land, even in painted lakes. */
public final class LocalWater {
    private record Basin(float x,float y,float radius,float level,List<Design.Mark> drawings){}
    private final Landscape t;
    private final Map<Long,Basin> regions=new LinkedHashMap<>(128,.75f,true){protected boolean removeEldestEntry(Map.Entry<Long,Basin> e){return size()>1024;}};
    private final List<Basin> drawn=new ArrayList<>();
    private static final float SPACING=384,BANK=24;
    private static final Basin NONE=new Basin(0,0,0,0,null);
    LocalWater(Landscape t){this.t=t;
        for(var m:t.design.marks)if(m.kind()=='g'&&m.type()==0&&m.strength()>0){
            float low=Float.POSITIVE_INFINITY;int[] a=m.xy();
            for(int i=2;i<a.length;i+=2){int n=Math.max(1,(int)Math.ceil(Math.hypot(a[i]-a[i-2],a[i+1]-a[i-1])/16));
                for(int j=0;j<=n;j++){float f=(float)j/n;low=Math.min(low,t.backgroundHeight(a[i-2]+(a[i]-a[i-2])*f,a[i-1]+(a[i+1]-a[i-1])*f));}}
            List<Design.Mark> connected=new ArrayList<>();connected.add(m);float plane=Math.max(0,low-.2f);
            // Strokes with touching banks belong to one basin. Merge transitively
            // so repainting a pond cannot introduce a second, sloping waterline.
            boolean merged;do{merged=false;
                for(int i=drawn.size()-1;i>=0;i--){Basin other=drawn.get(i);boolean touches=false;
                    for(var stroke:connected)for(var b:other.drawings)if(touch(stroke,b)){touches=true;break;}
                    if(touches){connected.addAll(other.drawings);plane=Math.min(plane,other.level);drawn.remove(i);merged=true;}
                }
            }while(merged);
            drawn.add(new Basin(0,0,0,plane,List.copyOf(connected)));
        }
    }
    private static float radius(Design.Mark m){return m.radius()*(float)Math.sqrt(m.strength()/100f);}
    private static boolean touch(Design.Mark a,Design.Mark b){
        float pad=radius(a)+radius(b)+BANK*2;
        if(a.x0()-pad>b.x1()||b.x0()-pad>a.x1()||a.y0()-pad>b.y1()||b.y0()-pad>a.y1())return false;
        int[] p=a.xy(),q=b.xy();
        for(int i=2;i<p.length;i+=2)for(int j=2;j<q.length;j+=2){
            if(java.awt.geom.Line2D.linesIntersect(p[i-2],p[i-1],p[i],p[i+1],q[j-2],q[j-1],q[j],q[j+1]))return true;
            if(Design.lineDistance(p[i-2],p[i-1],q[j-2],q[j-1],q[j],q[j+1])<=pad||Design.lineDistance(p[i],p[i+1],q[j-2],q[j-1],q[j],q[j+1])<=pad||Design.lineDistance(q[j-2],q[j-1],p[i-2],p[i-1],p[i],p[i+1])<=pad||Design.lineDistance(q[j],q[j+1],p[i-2],p[i-1],p[i],p[i+1])<=pad)return true;
        }return false;
    }
    private synchronized Basin region(int rx,int ry){
        long key=Catalog.key(rx,ry);Basin old=regions.get(key);if(old!=null)return old;
        if(t.lakeThreshold<=0||t.lattice(rx,ry,7011)>Math.min(1,t.lakeThreshold*2.4f)){regions.put(key,NONE);return NONE;}
        float cx=(rx+.5f)*SPACING+(t.lattice(rx,ry,7013)-.5f)*64,cy=(ry+.5f)*SPACING+(t.lattice(rx,ry,7019)-.5f)*64;
        float radius=Math.min(70,(28+t.lattice(rx,ry,7027)*36)*(.8f+t.lakeThreshold*.8f)),best=Float.POSITIVE_INFINITY;
        Basin result=NONE;
        for(int candidate=0;candidate<5;candidate++){
            float x=cx+(candidate==1?-24:candidate==2?24:0),y=cy+(candidate==3?-24:candidate==4?24:0);
            if(x-radius<16||y-radius<16||x+radius>64240||y+radius>64240||Math.hypot(x-Terrain.SPAWN,y-Terrain.SPAWN)<radius+48)continue;
            float low=t.backgroundHeight(x,y),high=low;
            for(int i=0;i<8;i++){double angle=i*Math.PI/4;float h=t.backgroundHeight(x+(float)Math.cos(angle)*radius,y+(float)Math.sin(angle)*radius);low=Math.min(low,h);high=Math.max(high,h);}
            float score=(high-low)*4+low*.2f;
            if(high-low<=2.5f&&score<best){best=score;result=new Basin(x,y,radius,Math.max(0,low-.2f),null);}
        }
        // Painted banks own their surrounding ground; do not leave a second
        // generated lake meeting them at a different elevation.
        if(result!=NONE)for(Basin paint:drawn)if(distance(paint,result.x,result.y)<result.radius*1.5f+BANK*2){result=NONE;break;}
        regions.put(key,result);return result;
    }
    private float distance(Basin b,float x,float y){
        if(b.drawings!=null){float d=Float.POSITIVE_INFINITY;for(var m:b.drawings)if(m.near((int)x,(int)y,m.radius()+192))d=Math.min(d,m.distance(x,y)-radius(m));return d;}
        float dx=(x-b.x)*.9f,dy=(y-b.y)*1.12f;
        float edge=(t.noise(x/37,y/37,7039)-.5f)*b.radius*.25f+(t.noise(x/83,y/83,7043)-.5f)*b.radius*.4f;
        return (float)Math.hypot(dx,dy)-b.radius+edge;
    }
    private Basin at(float x,float y){
        Basin found=NONE;
        int rx=(int)Math.floor(x/SPACING),ry=(int)Math.floor(y/SPACING);
        // Radius, centre jitter and bank width keep each generated basin
        // inside its survey cell. Banks never meet a different water plane.
        Basin b=region(rx,ry);
        if(b!=NONE&&Math.abs(x-b.x)<=b.radius*1.5f+BANK&&Math.abs(y-b.y)<=b.radius*1.5f+BANK){
            float d=distance(b,x,y);if(d<BANK)found=b;
        }
        // Explicit strokes take priority; one connected stroke has one plane.
        for(Basin paint:drawn)if(distance(paint,x,y)<BANK)found=paint;
        return found;
    }
    public float level(float x,float y){Basin b=at(x,y);return b==NONE?Float.NaN:b.level;}
    public float height(float x,float y,float base){Basin b=at(x,y);if(b==NONE)return base;
        float weight=(1-Terrain.smooth(0,BANK,distance(b,x,y)))*(1-Terrain.smooth(2,3,Math.abs(base-b.level)));
        return base+(b.level-base)*weight;
    }
    public boolean water(int x,int y){
        Basin b=at(x+.5f,y+.5f);if(b==NONE||distance(b,x+.5f,y+.5f)>-2)return false;
        for(float[] d:new float[][]{{0,0},{1,0},{0,1},{1,1},{.5f,.5f}}){float xx=x+d[0],yy=y+d[1];
            if(!at(xx,yy).equals(b)||distance(b,xx,yy)>0||Math.abs(t.backgroundHeight(xx,yy)-b.level)>1.999f)return false;}
        return true;
    }
}
