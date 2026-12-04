package azasgenerator;

import java.nio.ByteBuffer;
import zombie.core.opengl.RenderThread;
import zombie.core.textures.Texture;
import zombie.core.textures.TextureID;
import org.lwjgl.opengl.GL11;

/** The worker produces pixels only. All GPU work stays on the game's render thread. */
public final class PreviewImages {
    private static final PreviewJobs jobs=new PreviewJobs();
    private static final Object lock=new Object();
    // Rotate upload targets so the displayed image is never changed under the UI.
    private static Texture[] images=new Texture[3];
    private static final ByteBuffer uploadBuffer=ByteBuffer.allocateDirect(1024*1024*4);
    private static int next;
    private static long requested,queued,ready;
    private static Texture displayed,inUse;
    private static String failure="";
    public static long request(Terrain t,int x,int y,int step,int size,int mode){
        synchronized(lock){requested=jobs.request(t,x,y,step,size,mode);queued=ready=0;failure="";return requested;}
    }
    public static long requestArea(Terrain t,int x,int y,int span,int size,int mode){
        synchronized(lock){requested=jobs.requestArea(t,x,y,span,size,mode);queued=ready=0;failure="";return requested;}
    }
    public static String state(long id){
        synchronized(lock){
            if(id!=requested)return "cancelled";
            if(!failure.isEmpty())return "ERROR:"+failure;
            String error=jobs.error(id);if(!error.isEmpty())return "ERROR:"+error;
            if(ready==id)return "ready";
            PreviewJobs.Frame frame=jobs.result(id);
            if(frame!=null&&queued!=id){queued=id;RenderThread.queueInvokeOnRenderContext(()->upload(frame));}
            return "pending";
        }
    }
    private static void upload(PreviewJobs.Frame frame){
        synchronized(lock){
            if(frame.id()!=requested)return;
            try{
                PreviewJobs.Image image=frame.image();int size=image.size(),slot=next++%images.length;
                while(inUse!=null&&images[slot]==inUse)slot=next++%images.length;
                Texture texture=images[slot];
                if(texture==null||texture.getWidth()!=size){if(texture!=null)texture.destroy();texture=new Texture(new TextureID(size,size,35,true),"AzasInfiniteGenerator preview");images[slot]=texture;}
                int padded=1;while(padded<size)padded*=2;
                ByteBuffer rgba=uploadBuffer;rgba.clear();rgba.limit(padded*padded*4);
                // Replicate edge texels into padding so filtered edges cannot bleed black.
                for(int y=0;y<padded;y++)for(int x=0;x<padded;x++){
                    int color=image.pixels()[Math.min(y,size-1)*size+Math.min(x,size-1)],at=(y*padded+x)*4;
                    rgba.put(at,(byte)(color>>16));rgba.put(at+1,(byte)(color>>8));rgba.put(at+2,(byte)color);rgba.put(at+3,(byte)255);
                }
                texture.setData(rgba);
                texture.getTextureId().setMinFilter(image.smooth()?GL11.GL_LINEAR:GL11.GL_NEAREST);
                texture.getTextureId().setMagFilter(image.smooth()?GL11.GL_LINEAR:GL11.GL_NEAREST);
                // Native setters only store flags. Apply them now even if this
                // upload target is already bound and the next draw skips binding.
                texture.getTextureId().bindalways();
                displayed=texture;ready=frame.id();
            }catch(Exception e){failure="Preview image failed: "+e.getMessage();}
        }
    }
    public static Texture texture(long id){synchronized(lock){if(ready!=id||requested!=id)return null;inUse=displayed;return displayed;}}
    public static float low(long id){PreviewJobs.Frame f=jobs.result(id);return f==null?0:f.image().low();}
    public static float high(long id){PreviewJobs.Frame f=jobs.result(id);return f==null?0:f.image().high();}
    public static void cancel(long id){synchronized(lock){if(requested==id){jobs.cancel(id);requested=queued=ready=0;}}}
    public static void close(){
        synchronized(lock){
            jobs.clear();requested=queued=ready=0;displayed=inUse=null;failure="";next=0;
            Texture[] old=images;images=new Texture[3];
            RenderThread.queueInvokeOnRenderContext(()->{for(Texture texture:old)if(texture!=null)texture.destroy();});
        }
    }
}
