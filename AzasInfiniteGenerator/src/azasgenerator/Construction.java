package azasgenerator;

import java.util.*;

/** Prepared sites are deterministic fields, applied only during first generation.
 * Survey methods never read this field: planning cannot recurse into construction. */
public final class Construction {
    private final Landscape t;
    public final boolean roads,lots;
    public final int shoulder,apron,blend;
    private final float grid;
    private final RoadGrading localRoads;
    private final Map<Long,Float> grades=new LinkedHashMap<>(128,.75f,true){protected boolean removeEldestEntry(Map.Entry<Long,Float> e){return size()>4096;}};
    Construction(Landscape t,Rules r){this.t=t;roads=r.on("RoadEarthworks",false);lots=r.on("LotEarthworks",false);
        shoulder=r.integer("RoadShoulder",2,0,8);apron=r.integer("LotApron",3,1,12);blend=r.integer("EarthworkBlend",8,2,24);
        // Smoothstep's derivative is at most 1.5. This grid spacing bounds the
        // grade in both axes, including diagonals and intersections.
        grid=Math.max(64,(float)Math.ceil(t.amplitude*2.122f/(r.num("RoadMaxSlope",25,5,100)/100f)));
        localRoads=t.localTerrain?new RoadGrading(t):null;
    }
    private synchronized float gradeNode(int x,int y){long key=Catalog.key(x,y);Float old=grades.get(key);if(old!=null)return old;
        float xx=x*grid,yy=y*grid,d=grid*.25f,value=0;
        for(float[] p:new float[][]{{0,0},{d,0},{-d,0},{0,d},{0,-d}})value+=t.surveyHeight(xx+p[0],yy+p[1])/5;
        value=Math.max(t.amplitude*(t.lakeThreshold+.035f),value);grades.put(key,value);return value;
    }
    public float roadHeight(float x,float y){if(localRoads!=null)return localRoads.height(x,y);int ix=(int)Math.floor(x/grid),iy=(int)Math.floor(y/grid);float u=Terrain.smooth(0,1,x/grid-ix),v=Terrain.smooth(0,1,y/grid-iy);
        float a=gradeNode(ix,iy),b=gradeNode(ix+1,iy),c=gradeNode(ix,iy+1),d=gradeNode(ix+1,iy+1);return (a+(b-a)*u)*(1-v)+(c+(d-c)*u)*v;
    }
    private float roadWeight(float x,float y){if(!roads)return 0;float distance=t.roadDistanceToSurface(x,y);
        return 1-Terrain.smooth(shoulder,shoulder+blend,distance);
    }
    public boolean roadbed(int x,int y){return roads&&t.roadDistanceToSurface(x+.5f,y+.5f)<=shoulder;}
    public Lots.Plot site(int x,int y,int extra){return lots?t.lots.plot(x,y,apron+extra):null;}
    public boolean prepared(int x,int y){return roadbed(x,y)||site(x,y,0)!=null;}
    public boolean fillsWater(int x,int y){
        if(!roads&&!lots)return false;
        if((!roads||t.roadDistanceToSurface(x,y)>shoulder+blend+2)&&site(x,y,blend+2)==null&&t.commons.nearbyBlocks(x,y).isEmpty())return false;
        float plane=t.waterLevel(x+.5f,y+.5f);if(!Float.isFinite(plane))return false;
        for(float[] p:new float[][]{{0,0},{1,0},{0,1},{1,1},{.5f,.5f}})if(height(x+p[0],y+p[1])>plane+.00001f)return true;
        return false;
    }
    public float height(float x,float y){return height(x,y,false);}
    public float visualHeight(float x,float y){return height(x,y,true);}
    private float height(float x,float y,boolean foundationSafety){float base=t.surveyHeight(x,y);if(!roads&&!lots&&!foundationSafety)return base;
        float rw;
        if(localRoads!=null&&roads){var road=localRoads.sample(x,y);rw=road.weight();base+=(road.height()-base)*rw;}
        else {rw=roadWeight(x,y);if(rw>0)base+=(roadHeight(x,y)-base)*rw;}
        if(lots||foundationSafety){
            // A nearby plot's apron cannot capture another building's interior.
            Lots.Plot p=t.lots.plot((int)Math.floor(x),(int)Math.floor(y),1);
            if(p==null)p=t.lots.plot((int)Math.floor(x),(int)Math.floor(y),apron+blend);
            if(p!=null){float distance=Math.max(Math.max(p.x()-x,x-p.x()-p.building().width()),Math.max(p.y()-y,y-p.y()-p.building().height()));
                float target=roads?roadHeight(p.x()+p.building().width()*.5f,p.y()+p.building().height()*.5f):t.surveyHeight(p.x()+p.building().width()*.5f,p.y()+p.building().height()*.5f);
                if(!t.localTerrain)target=Math.max(t.amplitude*(t.lakeThreshold+.035f),target);
                float weight=1-Terrain.smooth(apron,apron+blend,distance);
                // Roads own their travelled surface and shoulder; lot aprons meet it.
                // A foundation must be one plane, including its walls and roof.
                // Only the apron yields to a neighbouring road's blend zone.
                base+=(target-base)*weight*(distance<=0?1:1-rw);
            }else{
                int walk=t.rules.integer("Town_SidewalkWidth",2,1,4),inset=t.rules.integer("Town_RoadWidth",6,4,12)+walk;
                float sum=0,targets=0,cover=0;
                for(var b:t.commons.nearbyBlocks(x,y)){
                    boolean hamlet=t.commons.hamlet(b.x(),b.y());
                    int front=hamlet?4:inset,back=hamlet?4:walk;
                    float distance=Math.max(Math.max(b.x()+front-x,x-(b.x()+b.w()-back)),Math.max(b.y()+front-y,y-(b.y()+b.h()-back)));
                    float target=roadHeight(b.x()+b.w()*.5f,b.y()+b.h()*.5f);
                    // A real parcel wins over all neighbouring apron blends.
                    if(distance<=0)return target;
                    float weight=1-Terrain.smooth(0,blend,distance),influence=weight/Math.max(.000001f,1-weight);
                    sum+=influence;targets+=target*influence;cover=Math.max(cover,weight);
                }
                if(sum>0){
                    // Only the public walk joins the street grade; beyond a
                    // town edge the full blend extends into natural terrain.
                    float street=t.commons.streetDistance(x,y);
                    base+=(targets/sum-base)*cover*Terrain.smooth(0,walk,street);
                }
            }
        }return base;
    }
}
