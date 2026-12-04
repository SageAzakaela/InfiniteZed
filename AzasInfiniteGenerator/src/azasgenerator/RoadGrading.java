package azasgenerator;
import java.util.*;

/** Sample along actual road centrelines; lateral positions share one profile.
 * Intersecting beds blend locally. Surveying never reads constructed heights. */
final class RoadGrading {
    interface Visitor {void segment(float ax,float ay,float bx,float by,float radius,float influence);
        default void segment(float ax,float ay,float bx,float by,float radius){segment(ax,ay,bx,by,radius,1);}}
    record Sample(float height,float weight){}
    private record Key(float ax,float ay,float bx,float by){}
    private record Profile(float[] heights){float at(float f){float at=f*(heights.length-1);int i=Math.min(heights.length-2,(int)at);float u=Terrain.smooth(0,1,at-i);return heights[i]+(heights[i+1]-heights[i])*u;}}
    private final Landscape t;
    private final Map<Key,Profile> profiles=new LinkedHashMap<>(128,.75f,true){protected boolean removeEldestEntry(Map.Entry<Key,Profile> e){return size()>2048;}};
    RoadGrading(Landscape t){this.t=t;}
    private synchronized Profile profile(float ax,float ay,float bx,float by){
        Key key=new Key(ax,ay,bx,by);Profile old=profiles.get(key);if(old!=null)return old;
        int n=Math.max(1,(int)Math.ceil(Math.hypot(bx-ax,by-ay)/16));float[] h=new float[n+1];
        for(int i=0;i<=n;i++){float f=(float)i/n,x=ax+(bx-ax)*f,y=ay+(by-ay)*f;h[i]=t.surveyHeight(x,y);float water=t.waterLevel(x,y);if(t.amplitude>0&&Float.isFinite(water))h[i]=Math.max(h[i],water+.15f);}
        // Keep shared endpoints exact. Smooth only the interior of this road.
        float[] smooth=h.clone();for(int i=1;i<n;i++)smooth[i]=(h[i-1]+2*h[i]+h[i+1])*.25f;
        Profile result=new Profile(smooth);profiles.put(key,result);return result;
    }
    float height(float x,float y){return sample(x,y).height;}
    Sample sample(float x,float y){
        final float[] result={0,0,0};int shoulder=t.construction.shoulder,blend=t.construction.blend;
        t.visitRoads(x,y,(ax,ay,bx,by,radius,influence)->{
            float dx=bx-ax,dy=by-ay,len=dx*dx+dy*dy;
            if(len<.0001f)return;
            float f=Math.max(0,Math.min(1,((x-ax)*dx+(y-ay)*dy)/len));
            float d=(float)Math.hypot(x-ax-f*dx,y-ay-f*dy)-radius-shoulder;
            float weight=(1-Terrain.smooth(0,blend,d))*influence;if(weight<=0)return;
            result[2]=Math.max(result[2],weight);
            // An isolated bed is exactly level across its width. Nearby joins
            // share grades instead of choosing a different segment abruptly.
            weight=weight*weight*weight;
            result[0]+=profile(ax,ay,bx,by).at(f)*weight;result[1]+=weight;
        });
        return new Sample(result[1]>0?result[0]/result[1]:t.surveyHeight(x,y),result[2]);
    }
}
