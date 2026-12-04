package azasgeneratorhills;

import azasgenerator.*;
import java.util.concurrent.*;
import java.util.function.BooleanSupplier;
import viewpoint.core.Frame;
import viewpoint.platform.GlProgram;
import org.lwjgl.opengl.*;

/** Immutable, world-aligned terrain samples shared by geometry and actors.
 * The worker only reads the generator; it never touches game objects or GL.
 * Unit-spaced near terrain preserves prepared foundations. Distant terrain is
 * a coarser LOD, blended into the analytic survey outside the far map. */
public final class HeightAtlas {
    public record Grid(int x,int y,int step,int size,int fade,float[] data) {
        public float weight(float px,float py){float d=Math.min(Math.min(px-x,py-y),Math.min(x+(size-1)*step-px,y+(size-1)*step-py));return Terrain.smooth(0,fade,d);}
        public float sample(float px,float py){
            float xx=Math.max(0,Math.min(size-1.001f,(px-x)/step)),yy=Math.max(0,Math.min(size-1.001f,(py-y)/step));
            int ix=(int)xx,iy=(int)yy;float u=xx-ix,v=yy-iy;
            float a=data[iy*size+ix],b=data[iy*size+ix+1],c=data[(iy+1)*size+ix],d=data[(iy+1)*size+ix+1];
            return (a+(b-a)*u)*(1-v)+(c+(d-c)*u)*v;
        }
        private Float reused(int px,int py){int xx=px-x,yy=py-y;if(xx<0||yy<0||xx%step!=0||yy%step!=0||xx/step>=size||yy/step>=size)return null;return data[(yy/step)*size+xx/step];}
    }
    public record Snapshot(Terrain terrain,int cx,int cy,Grid near,Grid far) {
        public float height(float x,float y){float h=survey(terrain,x,y),w=far.weight(x,y);if(w>0)h+=(far.sample(x,y)-h)*w;w=near.weight(x,y);return w>0?h+(near.sample(x,y)-h)*w:h;}
    }
    private static final ExecutorService worker=Executors.newSingleThreadExecutor(r->{Thread t=new Thread(r,"AIG visual terrain");t.setDaemon(true);return t;});
    private static volatile long generation;
    private static volatile String error;
    private static Future<Snapshot> pending;
    private static Snapshot ready,frame,uploaded;
    private static Terrain recipe;
    private static int requestedX,requestedY;
    private static Frame lastFrame;
    private static long lastNumber=Long.MIN_VALUE;
    private static int nearTexture,farTexture,nearUnit,farUnit;
    public static float survey(Terrain t,float x,float y){return t instanceof Landscape l?(l.localTerrain?l.backgroundHeight(x,y):l.surveyHeight(x,y)):t.height(x,y);}
    public static float surface(Terrain t,float x,float y){return t instanceof Landscape l?l.construction.visualHeight(x,y):t.height(x,y);}
    public static Snapshot build(Terrain t,int cx,int cy,Snapshot previous,BooleanSupplier cancelled){
        if(previous!=null&&previous.terrain()!=t)previous=null;
        Grid near=grid(t,cx-384,cy-384,1,769,64,previous==null?null:previous.near(),cancelled);
        Grid far=grid(t,cx-4096,cy-4096,32,257,512,previous==null?null:previous.far(),cancelled);
        return new Snapshot(t,cx,cy,near,far);
    }
    private static Grid grid(Terrain t,int x,int y,int step,int n,int fade,Grid previous,BooleanSupplier cancelled){
        float[] values=new float[n*n];
        for(int yy=0;yy<n;yy++){
            if(cancelled.getAsBoolean()||Thread.currentThread().isInterrupted())throw new CancellationException();
            for(int xx=0;xx<n;xx++){
                int px=x+xx*step,py=y+yy*step;Float old=previous==null?null:previous.reused(px,py);
                float h=old==null?surface(t,px,py):old;if(!Float.isFinite(h))throw new IllegalStateException("Non-finite terrain height");values[yy*n+xx]=h;
            }
        }return new Grid(x,y,step,n,fade,values);
    }
    public static synchronized void prepare(Frame f){
        if(lastFrame==f&&lastNumber==f.number&&recipe==World.terrain)return;
        lastFrame=f;lastNumber=f.number;pump(World.terrain,f.camX,f.camY);
    }
    public static synchronized void pump(Terrain t,float x,float y){
        int cx=Math.round(x/128)*128,cy=Math.round(y/128)*128;
        if(recipe!=t){generation++;if(pending!=null)pending.cancel(true);pending=null;ready=null;frame=null;recipe=t;error=null;}
        if(pending!=null&&pending.isDone()){
            try{Snapshot result=pending.get();if(result.terrain()==t)ready=result;}
            catch(CancellationException ignored){}
            catch(Exception e){error="Terrain preparation failed: "+e.getClass().getSimpleName();System.err.println("[AIG Hills] "+error+": "+e);}
            pending=null;
        }
        // A teleport must not reuse a stale near map for the new camera.
        frame=ready!=null&&Math.abs(x-ready.cx())<=256&&Math.abs(y-ready.cy())<=256?ready:null;
        if(pending!=null&&(Math.abs(cx-requestedX)>256||Math.abs(cy-requestedY)>256)){generation++;pending.cancel(true);pending=null;}
        if(pending==null&&error==null&&(ready==null||ready.cx()!=cx||ready.cy()!=cy)){
            requestedX=cx;requestedY=cy;long ticket=++generation;Snapshot previous=ready;
            pending=worker.submit(()->build(t,cx,cy,previous,()->generation!=ticket));
        }
    }
    public static synchronized boolean ready(){return frame!=null&&frame.terrain()==World.terrain;}
    public static synchronized float height(float x,float y){return ready()?frame.height(x,y):0;}
    public static synchronized String status(){return error!=null?error:ready()?"ready":"Preparing the visible terrain; it will appear when the height maps are ready.";}
    /** Offline fixture entry point; normal rendering always uses the worker. */
    public static synchronized void usePrepared(Snapshot s){generation++;if(pending!=null)pending.cancel(true);pending=null;recipe=s.terrain();ready=frame=s;lastFrame=null;error=null;}
    public static synchronized void clear(){generation++;if(pending!=null)pending.cancel(true);pending=null;ready=frame=null;recipe=null;lastFrame=null;error=null;}
    public static synchronized Snapshot current(){return ready()?frame:null;}
    public static void uniforms(GlProgram p){
        Snapshot s=current();p.setInt("aigAtlasEnabled",s==null?0:1);if(s==null)return;
        if(nearTexture==0){int units=GL11.glGetInteger(GL20.GL_MAX_COMBINED_TEXTURE_IMAGE_UNITS);if(units<96)throw new IllegalStateException("Insufficient free Viewpoint texture units");nearUnit=units-1;farUnit=units-2;nearTexture=GL11.glGenTextures();farTexture=GL11.glGenTextures();}
        int active=GL11.glGetInteger(GL13.GL_ACTIVE_TEXTURE);
        try{
            bind(nearUnit,nearTexture,s.near(),uploaded!=s);bind(farUnit,farTexture,s.far(),uploaded!=s);uploaded=s;
            p.setInt("aigNearHeight",nearUnit);p.setInt("aigFarHeight",farUnit);
            params(p,"aigNearGrid",s.near());params(p,"aigFarGrid",s.far());
        }finally{GL13.glActiveTexture(active);}
    }
    private static void params(GlProgram p,String key,Grid g){p.set(key,(float)g.x(),(float)g.y(),(float)g.step(),(float)g.size());}
    private static void bind(int unit,int texture,Grid g,boolean upload){
        GL13.glActiveTexture(GL13.GL_TEXTURE0+unit);GL11.glBindTexture(GL11.GL_TEXTURE_2D,texture);GL33.glBindSampler(unit,0);
        if(upload){
            int alignment=GL11.glGetInteger(GL11.GL_UNPACK_ALIGNMENT),row=GL11.glGetInteger(GL11.GL_UNPACK_ROW_LENGTH),
                skipRows=GL11.glGetInteger(GL11.GL_UNPACK_SKIP_ROWS),skipPixels=GL11.glGetInteger(GL11.GL_UNPACK_SKIP_PIXELS),buffer=GL11.glGetInteger(GL21.GL_PIXEL_UNPACK_BUFFER_BINDING);
            try{
                GL15.glBindBuffer(GL21.GL_PIXEL_UNPACK_BUFFER,0);GL11.glPixelStorei(GL11.GL_UNPACK_ALIGNMENT,4);GL11.glPixelStorei(GL11.GL_UNPACK_ROW_LENGTH,0);GL11.glPixelStorei(GL11.GL_UNPACK_SKIP_ROWS,0);GL11.glPixelStorei(GL11.GL_UNPACK_SKIP_PIXELS,0);
                GL11.glTexParameteri(GL11.GL_TEXTURE_2D,GL11.GL_TEXTURE_MIN_FILTER,GL11.GL_NEAREST);GL11.glTexParameteri(GL11.GL_TEXTURE_2D,GL11.GL_TEXTURE_MAG_FILTER,GL11.GL_NEAREST);GL11.glTexParameteri(GL11.GL_TEXTURE_2D,GL11.GL_TEXTURE_WRAP_S,GL12.GL_CLAMP_TO_EDGE);GL11.glTexParameteri(GL11.GL_TEXTURE_2D,GL11.GL_TEXTURE_WRAP_T,GL12.GL_CLAMP_TO_EDGE);GL11.glTexImage2D(GL11.GL_TEXTURE_2D,0,GL30.GL_R32F,g.size(),g.size(),0,GL11.GL_RED,GL11.GL_FLOAT,g.data());
            }finally{
                GL15.glBindBuffer(GL21.GL_PIXEL_UNPACK_BUFFER,buffer);GL11.glPixelStorei(GL11.GL_UNPACK_ALIGNMENT,alignment);GL11.glPixelStorei(GL11.GL_UNPACK_ROW_LENGTH,row);GL11.glPixelStorei(GL11.GL_UNPACK_SKIP_ROWS,skipRows);GL11.glPixelStorei(GL11.GL_UNPACK_SKIP_PIXELS,skipPixels);
            }
        }
    }
}
