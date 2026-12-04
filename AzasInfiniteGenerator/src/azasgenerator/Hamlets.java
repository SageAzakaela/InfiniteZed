package azasgenerator;

import java.util.*;

/** Small whole-block reservations on existing regional roads. No new street grid.
 * Eligibility reads only raw surveys, never generated ground or construction. */
final class Hamlets {
    private final Landscape t;
    private final Commons commons;
    private final int spacing,settlement;
    private final float chance;
    private final TownLinks links;
    private final Map<Long,List<BlockLayout.Block>> regions=new LinkedHashMap<>(64,.75f,true){protected boolean removeEldestEntry(Map.Entry<Long,List<BlockLayout.Block>> e){return size()>128;}};
    Hamlets(Landscape t,Commons commons,Rules r,int spacing,int settlement,TownLinks links){this.t=t;this.commons=commons;this.spacing=spacing;this.settlement=settlement;this.links=links;chance=r.num("HamletFrequency",.55f,0,1);}
    List<BlockLayout.Block> sites(int rx,int ry){
        long key=Catalog.key(rx,ry);var old=regions.get(key);if(old!=null)return old;
        List<BlockLayout.Block> result=new ArrayList<>();
        if(t.lattice(rx,ry,9721)<chance){
            int axis=t.lattice(rx,ry,9722)<.5f?0:1;
            for(int attempt=0;attempt<3&&result.isEmpty();attempt++){
                float along=settlement+160+(spacing-settlement-320)*(.35f+attempt*.15f);
                float ox=Commons.ORIGIN+rx*spacing,oy=Commons.ORIGIN+ry*spacing;
                float x=ox+(axis==0?along:3),y=oy+(axis==1?along:3);
                if(links!=null){
                    float target=(axis==0?ox:oy)+along;boolean found=false;
                    for(var s:links.owner(rx,ry)){
                        float a=axis==0?s.ax():s.ay(),b=axis==0?s.bx():s.by();
                        if(b<=a||target<a||target>b||Math.abs(axis==0?s.by()-s.ay():s.bx()-s.ax())>b-a)continue;
                        float u=(target-a)/(b-a);x=s.ax()+(s.bx()-s.ax())*u;y=s.ay()+(s.by()-s.ay())*u;found=true;break;
                    }
                    if(!found)continue;
                }
                var block=commons.blockAt((int)x,(int)y);
                if(block!=null&&suitable(block))result.add(block);
            }
        }
        var frozen=List.copyOf(result);regions.put(key,frozen);return frozen;
    }
    private boolean suitable(BlockLayout.Block b){
        if(!commons.available(b)||commons.city(b.x(),b.y()))return false;
        int minW=t.rules.integer("Town_WidthMin",12,10,64)+12,minH=t.rules.integer("Town_DepthMin",18,12,64)+12;
        if(b.w()<minW||b.h()<minH)return false;
        float low=Float.POSITIVE_INFINITY,high=Float.NEGATIVE_INFINITY;int road=0;
        for(int y=b.y();y<b.y()+b.h();y+=8)for(int x=b.x();x<b.x()+b.w();x+=8){
            if(t.unreservedGround(x,y)==0)return false;
            float h=t.surveyHeight(x,y);low=Math.min(low,h);high=Math.max(high,h);
            if(high-low>4)return false;
            if(commons.connection(x,y,4))road++;
        }
        return road>0;
    }
    boolean contains(int x,int y){
        if(x<0||y<0||x>=64256||y>=64256)return false;
        int rx=Math.floorDiv(x-Commons.ORIGIN,spacing),ry=Math.floorDiv(y-Commons.ORIGIN,spacing);
        // Curving roads can cross into the neighbouring regional coordinate.
        for(int j=ry-1;j<=ry+1;j++)for(int i=rx-1;i<=rx+1;i++)for(var b:sites(i,j))
            if(x>=b.x()&&y>=b.y()&&x<b.x()+b.w()&&y<b.y()+b.h())return true;
        return false;
    }
}
