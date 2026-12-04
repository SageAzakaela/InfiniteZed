package azasgenerator;

import java.util.*;

/** Shared regional edges. Survey only unmodified relief, never generated roads. */
final class TownLinks {
    record Segment(float ax,float ay,float bx,float by) {}
    private final Landscape terrain;
    private final int spacing,settlement;
    private final float radius,bend;
    private final Map<Long,List<Segment>> owners=new LinkedHashMap<>(64,.75f,true){protected boolean removeEldestEntry(Map.Entry<Long,List<Segment>> e){return size()>96;}};
    private final Map<Long,List<Segment>> bins=new LinkedHashMap<>(128,.75f,true){protected boolean removeEldestEntry(Map.Entry<Long,List<Segment>> e){return size()>512;}};
    TownLinks(Landscape terrain,int spacing,int settlement,int width,float bend){this.terrain=terrain;this.spacing=spacing;this.settlement=settlement;radius=width*.5f;this.bend=bend;}
    synchronized List<Segment> owner(int rx,int ry){
        long key=Catalog.key(rx,ry);var old=owners.get(key);if(old!=null)return old;
        List<Segment> out=new ArrayList<>();
        for(int axis=0;axis<2;axis++){
            float ox=Commons.ORIGIN+rx*spacing+radius,oy=Commons.ORIGIN+ry*spacing+radius;
            float start=settlement+32,end=spacing-64,reach=Math.min(160,(end-start)*.3f)*bend;
            float ax=ox,ay=oy;
            // Straight approaches preserve every town's north and west street.
            float bx=ox+(axis==0?start:0),by=oy+(axis==1?start:0);
            out.add(new Segment(ax,ay,bx,by));ax=bx;ay=by;
            for(int step=1;step<=6;step++){
                float along=start+(end-start)*step/6,offset=0;
                if(step<6&&reach>0){
                    double best=Double.POSITIVE_INFINITY;
                    float preferred=(terrain.lattice(rx,ry,9400+axis*31+step)-.5f)*2*reach;
                    for(int candidate=-4;candidate<=4;candidate++){
                        float trial=reach*candidate/4;
                        bx=ox+(axis==0?along:trial);by=oy+(axis==1?along:trial);
                        if(bx<8||by<8||bx>=64248||by>=64248)continue;
                        double cost=Math.abs(trial-preferred)*.05+Math.hypot(bx-ax,by-ay)*.25;
                        float previous=terrain.surveyHeight(ax,ay);
                        for(int s=1;s<=8;s++){
                            float x=ax+(bx-ax)*s/8,y=ay+(by-ay)*s/8,h=terrain.surveyHeight(x,y);
                            cost+=Math.abs(h-previous)*5;
                            if(terrain.localTerrain?terrain.localWater.water((int)x,(int)y):terrain.amplitude>0&&h<=terrain.amplitude*(terrain.lakeThreshold+.003f))cost+=18;
                            previous=h;
                        }
                        if(cost<best){best=cost;offset=trial;}
                    }
                }
                bx=ox+(axis==0?along:offset);by=oy+(axis==1?along:offset);
                out.add(new Segment(ax,ay,bx,by));ax=bx;ay=by;
            }
            out.add(new Segment(ax,ay,ox+(axis==0?spacing:0),oy+(axis==1?spacing:0)));
        }
        var result=List.copyOf(out);owners.put(key,result);return result;
    }
    private List<Segment> at(float x,float y){
        int cx=Math.floorDiv((int)Math.floor(x),256),cy=Math.floorDiv((int)Math.floor(y),256);
        long key=Catalog.key(cx,cy);var old=bins.get(key);if(old!=null)return old;
        int rx=Math.floorDiv(cx*256-Commons.ORIGIN,spacing),ry=Math.floorDiv(cy*256-Commons.ORIGIN,spacing);
        List<Segment> out=new ArrayList<>();float halo=radius+40;
        for(int j=ry-1;j<=ry+1;j++)for(int i=rx-1;i<=rx+1;i++)for(var s:owner(i,j))
            if(Math.min(s.ax,s.bx)-halo<=(cx+1)*256&&Math.max(s.ax,s.bx)+halo>=cx*256&&Math.min(s.ay,s.by)-halo<=(cy+1)*256&&Math.max(s.ay,s.by)+halo>=cy*256)out.add(s);
        var result=List.copyOf(out);bins.put(key,result);return result;
    }
    synchronized float distance(float x,float y){float best=Float.POSITIVE_INFINITY;
        for(var s:at(x,y))best=Math.min(best,Design.lineDistance(x,y,s.ax,s.ay,s.bx,s.by)-radius);
        return best;
    }
    synchronized void visit(float x,float y,RoadGrading.Visitor visitor){for(var s:at(x,y))visitor.segment(s.ax,s.ay,s.bx,s.by,radius);}
}
