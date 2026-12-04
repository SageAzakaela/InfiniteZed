package azasgenerator;
import java.util.*;

/** Complete native roof surfaces over orthogonal wings, including their hidden sides. */
public final class Roofs {
    private record Wing(int x,int y,int w,int h){}
    private record Cap(int x,int y,int face,int tile,int rank){}
    private static void put(Map<Long,List<Catalog.Tile>> out,int x,int y,String sprite,String kind){out.computeIfAbsent(Catalog.key(x,y),k->new ArrayList<>()).add(new Catalog.Tile(1,sprite,kind));}
    public static void build(Map<Long,List<Catalog.Tile>> out,int[] rooms,int w,int h,int type,int style){
        // The ceiling is also the weather/collision surface. Slopes are additional
        // roof objects, never replacements for an upper-floor square's floor.
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)if(rooms[y*w+x]>0)put(out,x,y,Town.structure("roofFloor",0),"roof");
        if(style==4 || style==0&&type==1){
            // Low masonry parapets follow the actual outline, leaving courtyards open.
            for(int y=0;y<=h;y++)for(int x=0;x<=w;x++)for(int face=0;face<2;face++){
                boolean a=inside(rooms,w,h,x,y),b=inside(rooms,w,h,x-(face==1?1:0),y-(face==0?1:0));
                if(a!=b)put(out,x,y,Town.structure("parapet",face),"roofArt");
            }return;
        }
        int material=style==0?(type==2?2:0):Math.min(2,style-1);
        String palette="roof"+material;
        List<Wing> wings=new ArrayList<>();Map<String,Integer> previous=new HashMap<>();
        for(int y=0;y<h;y++){Map<String,Integer> next=new HashMap<>();for(int x=0;x<w;){
            if(rooms[y*w+x]==0){x++;continue;}int start=x;while(x<w&&rooms[y*w+x]>0)x++;int width=x-start;
            String key=start+":"+width;Integer old=previous.get(key);int index;
            if(old!=null){Wing a=wings.get(old);wings.set(old,new Wing(a.x,a.y,a.w,a.h+1));index=old;}
            else{index=wings.size();wings.add(new Wing(start,y,width,1));}next.put(key,index);
        }previous=next;}
        Map<String,Cap> caps=new LinkedHashMap<>();
        for(Wing a:wings){boolean ns=a.w<=a.h;int span=ns?a.w:a.h,length=ns?a.h:a.w;
            // Native 30-degree pieces cover six steps per slope. Wide structures
            // get several complete gables rather than stretched tile artwork.
            int bands=(span+10)/11,offset=0;
            for(int band=0;band<bands;band++){int width=span/bands+(band<span%bands?1:0);
                for(int i=0;i<width;i++){int distance=Math.min(i,width-1-i),rank=distance*2+1;
                    boolean peak=width%2==1&&i==width/2;boolean first=i<width/2;
                    int tile=peak?(ns?109-distance:96+distance):ns?(first?16+distance:13-distance):(first?29-distance:distance);
                    int cap=peak?(ns?40+distance:32+distance):ns?(first?16+distance:29-distance):(first?13-distance:distance);
                    for(int j=0;j<length;j++){int x=a.x+(ns?offset+i:j),y=a.y+(ns?j:offset+i);put(out,x,y,Town.structure(palette,tile),"roofArt");}
                    for(int end:new int[]{0,length}){int x=a.x+(ns?offset+i:end),y=a.y+(ns?end:offset+i),face=ns?0:1;
                        String key=x+":"+y+":"+face;Cap old=caps.get(key);if(old==null||rank>old.rank)caps.put(key,new Cap(x,y,face,cap,rank));
                    }
                }offset+=width;
            }
        }
        for(Cap c:caps.values())put(out,c.x,c.y,Town.structure("roofCaps",c.tile),"roofArt");
    }
    private static boolean inside(int[] a,int w,int h,int x,int y){return x>=0&&y>=0&&x<w&&y<h&&a[y*w+x]>0;}
}
