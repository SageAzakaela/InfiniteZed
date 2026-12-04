package azasgeneratorhills;
import azasgenerator.World;
import azasgenerator.Terrain;
import java.lang.reflect.Field;
import viewpoint.core.Frame;
import viewpoint.platform.GlProgram;
import viewpoint.platform.ShaderPacks;
import viewpoint.platform.IrisPacks;
import viewpoint.render.SceneData;
import viewpoint.render.ModelDraws;
import viewpoint.render.MousePick;
import me.zed_0xff.zombie_buddy.Exposer;

@Exposer.LuaClass(name="AzasInfiniteGeneratorHills")
public final class Heights {
    private static volatile float cameraX,cameraY;
    private static SceneData current;
    private static float[] modelBackup=new float[0];
    private static float[] farBackup=new float[0],shellBackup=new float[0];
    private static final float[] lightsBackup=new float[480],torchesBackup=new float[88],blobsBackup=new float[128];
    private static final Field values,count;
    private static final float MAX_CLEARANCE_LIFT=2f;
    private static final ThreadLocal<CameraPass> cameraPass=ThreadLocal.withInitial(CameraPass::new);
    private static final class CameraPass {
        Object drawer;
        final float[] beforeEye=new float[3],beforeDir=new float[3],afterEye=new float[3],afterDir=new float[3];
        void restore(Object next,float[] eye,float[] dir){
            if(drawer!=next)return;
            // Third-person providers can replace only the eye. Do not feed a
            // previously hill-adjusted pitch back into the next provider pass.
            if(java.util.Arrays.equals(dir,afterDir))System.arraycopy(beforeDir,0,dir,0,3);
            if(java.util.Arrays.equals(eye,afterEye))System.arraycopy(beforeEye,0,eye,0,3);
        }
        void before(Object next,float[] eye,float[] dir){drawer=next;System.arraycopy(eye,0,beforeEye,0,3);System.arraycopy(dir,0,beforeDir,0,3);}
        void after(float[] eye,float[] dir){System.arraycopy(eye,0,afterEye,0,3);System.arraycopy(dir,0,afterDir,0,3);}
    }
    static {try{values=ModelDraws.class.getDeclaredField("values");count=ModelDraws.class.getDeclaredField("count");values.setAccessible(true);count.setAccessible(true);}catch(Exception e){throw new ExceptionInInitializerError(e);}}
    public static boolean active(){return World.active() && available() && World.terrain.amplitude>0 && HeightAtlas.ready();}
    private static boolean available(){if(Shaders.failed || IrisPacks.active()!=null || ShaderPacks.drawn()==null)return false;String id=ShaderPacks.drawn().pack.id;return id.equals("normal")||id.equals("default")||id.equals("vivid")||id.equals("directors-cut")||id.equals("backrooms-vivid")||id.equals("backrooms-deep");}
    public static String status(){if(World.terrain.amplitude<=0)return "Hills are set to zero. Increase Relief height to see terrain.";if(Shaders.failed)return "Hills disabled: shader layout changed; see the game log.";if(IrisPacks.active()!=null)return "Hills unavailable with an Iris / Minecraft shader pack.";if(ShaderPacks.drawn()==null)return "Hills companion loaded; renderer will initialise in game.";if(!available())return "Choose Normal, Default, Vivid or an Azakaela shader pack for hills.";return "Hills: "+HeightAtlas.status()+" Switch to Viewpoint 3D to see the terrain relief.";}
    public static void eye(Frame frame,float[] eye){if(active()){eye[1]+=HeightAtlas.height(frame.camX-eye[0],frame.camY-eye[2]);}}
    private static final class CameraFields {
        static final Field frame,eye,dir;
        static {try{Class<?> c=Class.forName("viewpoint.SceneDrawer");frame=c.getDeclaredField("frame");eye=c.getDeclaredField("eye");dir=c.getDeclaredField("dir");frame.setAccessible(true);eye.setAccessible(true);dir.setAccessible(true);}catch(Exception e){throw new ExceptionInInitializerError(e);}}
    }
    public static void camera(Object drawer){
        try {
            Frame frame=(Frame)CameraFields.frame.get(drawer);
            float[] eye=(float[])CameraFields.eye.get(drawer),dir=(float[])CameraFields.dir.get(drawer);
            CameraPass pass=cameraPass.get();pass.restore(drawer,eye,dir);
            if(World.active() && World.terrain.amplitude>0)HeightAtlas.prepare(frame);else HeightAtlas.clear();
            if(!active()){pass.drawer=null;return;}
            pass.before(drawer,eye,dir);
            DirectorFocus.Target target=DirectorFocus.read(frame,eye,dir);
            if(target!=null)focusCamera(frame,eye,dir,target.x(),target.y(),target.height());
            else placeCamera(frame,eye,dir,!viewpoint.input.FreeCam.active);
            pass.after(eye,dir);
        }
        catch(ReflectiveOperationException e){Shaders.failed=true;throw new IllegalStateException("Wilderness camera layout changed",e);}
    }
    /** Move the chosen shot endpoints with the terrain. The player may wander
     * inside its dead zone without moving that shot's focus or creating a crane. */
    private static void focusCamera(Frame frame,float[] eye,float[] dir,float tx,float ty,float targetHeight){
        float ex=frame.camX-eye[0],ey=frame.camY-eye[2],base=eye[1]+HeightAtlas.height(ex,ey);
        float targetY=targetHeight+HeightAtlas.height(tx,ty);
        eye[1]=clearance(frame,ex,ey,tx,ty,base,targetY);
        float dx=ex-tx,dz=ey-ty,dy=targetY-eye[1];
        float norm=(float)Math.sqrt(dx*dx+dy*dy+dz*dz);
        if(norm>.001f){dir[0]=dx/norm;dir[1]=dy/norm;dir[2]=dz/norm;}
    }
    private static float clearance(Frame frame,float ex,float ey,float tx,float ty,float base,float targetY){
        float raised=base;
        for(int i=0;i<16;i++){
            float f=i/16f;
            float ground=HeightAtlas.height(ex+(tx-ex)*f,ey+(ty-ey)*f)-frame.camZ*2.4494896f;
            raised=Math.max(raised,(ground+.3f-targetY*f)/(1-f));
        }
        // An awkward low angle must not turn into a many-storey crane. Preserve
        // the shot; a steep ridge can briefly occlude it until the next recut.
        return Math.min(raised,base+MAX_CLEARANCE_LIFT);
    }
    /** Render-only: never change the flat gameplay camera or collision squares. */
    public static void placeCamera(Frame frame,float[] eye,float[] dir,boolean followsPlayer){
        float ex=frame.camX-eye[0],ey=frame.camY-eye[2];
        float base=eye[1],lift=HeightAtlas.height(ex,ey);
        float dx=eye[0]-frame.eyeX,dz=eye[2]-frame.eyeZ;
        float horizontal=dir[0]*dir[0]+dir[2]*dir[2];
        float distance=horizontal>.0001f?-(dx*dir[0]+dz*dir[2])/horizontal:0;
        // Preserve the camera's original shot and aim offset. Retarget its focus
        // plane after displacement; first person keeps the player's look pitch.
        if(followsPlayer && dx*dx+dz*dz>.36f && distance>.5f && distance<256){
            float tx=ex-dir[0]*distance,ty=ey-dir[2]*distance;
            float targetY=Math.max(base+dir[1]*distance,.3f-frame.camZ*2.4494896f)+HeightAtlas.height(tx,ty);
            float raised=clearance(frame,ex,ey,tx,ty,base+lift,targetY);
            eye[1]=raised;
            dir[1]=(targetY-raised)/distance;
            float norm=(float)Math.sqrt(horizontal+dir[1]*dir[1]);
            for(int i=0;i<3;i++)dir[i]/=norm;
        }else eye[1]=base+lift;
    }
    public static void begin(SceneData scene){
        end();cameraX=(float)-scene.originX;cameraY=(float)-scene.originZ;
        if(!active())return;
        current=scene;
        try {
            float[] v=(float[])values.get(scene.models);int n=count.getInt(scene.models)*60;
            if(modelBackup.length<n)modelBackup=new float[n];System.arraycopy(v,0,modelBackup,0,n);
            for(int i=0;i<n;i+=60){
                v[i+13]+=HeightAtlas.height(cameraX-v[i+12],cameraY-v[i+14]);
                v[i+49]+=HeightAtlas.height(cameraX-v[i+48],cameraY-v[i+50]);
                v[i+25]+=HeightAtlas.height(cameraX-v[i+24],cameraY-v[i+26]);
            }
            // Expand existing culling bounds without moving the far-cell origins.
            if(farBackup.length<scene.farCount)farBackup=new float[scene.farCount];
            for(int i=0;i<scene.farCount;i++){farBackup[i]=scene.far[i].maxHeight;scene.far[i].maxHeight+=World.terrain.amplitude/2.4494896f;}
            if(shellBackup.length<scene.shellCount)shellBackup=new float[scene.shellCount];
            for(int i=0;i<scene.shellCount;i++){shellBackup[i]=scene.shells[i].top;scene.shells[i].top+=World.terrain.amplitude/2.4494896f;}
            liftPoints(scene.lights,lightsBackup,scene.lightCount,10);
            liftPoints(scene.torches,torchesBackup,scene.torchCount,11);
            liftPoints(scene.blobs,blobsBackup,scene.blobCount,4);
        }catch(Exception e){end();Shaders.failed=true;throw new IllegalStateException("Wilderness height frame",e);}
    }
    private static void liftPoints(float[] points,float[] backup,int count,int stride){System.arraycopy(points,0,backup,0,count*stride);for(int i=0;i<count*stride;i+=stride)points[i+1]+=HeightAtlas.height(cameraX-points[i],cameraY-points[i+2]);}
    public static void end(){if(current==null)return;SceneData s=current;current=null;try{System.arraycopy(modelBackup,0,(float[])values.get(s.models),0,count.getInt(s.models)*60);for(int i=0;i<s.farCount;i++)s.far[i].maxHeight=farBackup[i];for(int i=0;i<s.shellCount;i++)s.shells[i].top=shellBackup[i];System.arraycopy(lightsBackup,0,s.lights,0,s.lightCount*10);System.arraycopy(torchesBackup,0,s.torches,0,s.torchCount*11);System.arraycopy(blobsBackup,0,s.blobs,0,s.blobCount*4);}catch(Exception e){Shaders.failed=true;}}
    public static void uniform(GlProgram p){if(!p.has("aigSettings"))return;Terrain t=World.terrain;p.set("aigSettings",t.amplitude,t.hillScale,t.water,active()?1f:0f);p.set("aigShape",(float)t.revision(),t.hillContrast(),t.hillRoughness(),t.hillSpawn());p.set("aigRidges",0f,32f);if(t instanceof azasgenerator.Landscape land)p.set("aigLandforms",(float)land.hillModel,land.hillRidges,land.hillValleys,land.hillMeander);else p.set("aigLandforms",1f,0f,0f,0f);p.set("aigBasins",t instanceof azasgenerator.Landscape l&&l.levelWater&&!l.localTerrain?1f:0f,t.water);p.set("aigCamera",cameraX,cameraY);p.setInt("aigSeed",t.hash);PaintUniforms.apply(p,t);HeightAtlas.uniforms(p);}
    public static MousePick.Hit unwarp(MousePick.Hit hit){if(!active()||hit==null)return hit;double z=hit.z()-HeightAtlas.height((float)hit.x(),(float)hit.y())/2.4494895935058594;if(Math.abs(z-Math.rint(z))<.02)z=Math.rint(z);return new MousePick.Hit(hit.ask(),hit.x(),hit.y(),z,hit.dirX(),hit.dirY(),hit.dirUp());}
    public static void main(String[] args){System.out.println("[Aza Infinite Generator] 0.3.0 - Viewpoint visual hills and prepared terrain loaded");}
}
