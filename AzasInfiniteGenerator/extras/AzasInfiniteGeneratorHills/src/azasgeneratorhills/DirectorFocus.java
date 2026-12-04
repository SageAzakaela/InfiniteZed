package azasgeneratorhills;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.Map;
import viewpoint.core.Frame;

/** Optional, read-only access to Azakaela's Director's Cut frame snapshot.
 * No dependency JAR, camera state writes, or simulation-thread shot guesses. */
final class DirectorFocus {
    record Target(float x,float y,float height) {}
    private static final Field frames;
    private static final Method shot,x,y,h,tx,ty,th;
    private static boolean failed;
    static {
        Field f=null;Method s=null,xx=null,yy=null,hh=null,xt=null,yt=null,ht=null;
        try {
            ClassLoader loader=DirectorFocus.class.getClassLoader();
            Class<?> bridge=Class.forName("azakaela.directorscut.Bridge",false,loader);
            Class<?> render=Class.forName("azakaela.directorscut.Bridge$RenderShot",false,loader);
            Class<?> type=Class.forName("azakaela.directorscut.Director$Shot",false,loader);
            f=bridge.getDeclaredField("frames");f.setAccessible(true);
            s=render.getDeclaredMethod("shot");s.setAccessible(true);
            xx=type.getMethod("x");yy=type.getMethod("y");hh=type.getMethod("h");
            xt=type.getMethod("tx");yt=type.getMethod("ty");ht=type.getMethod("th");
        }catch(ClassNotFoundException absent){f=null;}
        catch(ReflectiveOperationException | RuntimeException changed){f=null;System.err.println("[Aza Infinite Generator] Director's Cut shot bridge unavailable; using the bounded generic hill camera: "+changed);}
        frames=f;shot=s;x=xx;y=yy;h=hh;tx=xt;ty=yt;th=ht;
    }
    static Target read(Frame frame,float[] eye,float[] dir){
        if(frames==null||failed||viewpoint.input.FreeCam.active)return null;
        try {
            Object data=((Map<?,?>)frames.get(null)).get(frame);if(data==null)return null;
            Object snapshot=shot.invoke(data);
            double ex=(double)x.invoke(snapshot),ey=(double)y.invoke(snapshot),height=(double)h.invoke(snapshot);
            double targetX=(double)tx.invoke(snapshot),targetY=(double)ty.invoke(snapshot),targetH=(double)th.invoke(snapshot);
            // lookAlong also builds preliminary first/third-person views. Only
            // use this target when Director's Cut actually supplied this eye.
            if(Math.abs(frame.camX-ex-eye[0])>.005||Math.abs(frame.camY-ey-eye[2])>.005
                    ||Math.abs(height-frame.camZ*2.4494896-eye[1])>.005)return null;
            double dx=ex-targetX,dy=targetH-height,dz=ey-targetY,length=Math.sqrt(dx*dx+dy*dy+dz*dz);
            if(!Double.isFinite(length)||length<.001||(dx*dir[0]+dy*dir[1]+dz*dir[2])/length<.9999)return null;
            return new Target((float)targetX,(float)targetY,(float)(targetH-frame.camZ*2.4494896));
        }catch(ReflectiveOperationException | RuntimeException changed){
            failed=true;System.err.println("[Aza Infinite Generator] Director's Cut shot bridge disabled; using the bounded generic hill camera: "+changed);return null;
        }
    }
}
