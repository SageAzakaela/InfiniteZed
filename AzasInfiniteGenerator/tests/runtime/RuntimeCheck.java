package iwtest;
import java.lang.reflect.*;
import java.util.*;
import azasgenerator.*;
import azasgeneratorhills.*;
import viewpoint.core.Frame;
import zombie.iso.IsoWorld;
import zombie.iso.worldgen.WorldGenChunk;
import zombie.iso.worldgen.biomes.Biome;

public final class RuntimeCheck {
    static Field field(Class<?> c,String n)throws Exception{Field f=c.getDeclaredField(n);f.setAccessible(true);return f;}
    static void check(boolean b,String message){if(!b)throw new AssertionError(message);}
    @SuppressWarnings("unchecked")
    public static void main(String[] args)throws Exception{
        zombie.ZomboidFileSystem.instance.setCacheDir(args[0]);
        zombie.ZomboidFileSystem.instance.base.setWithCatch(new java.io.File(args[1]));
        zombie.core.random.RandStandard.INSTANCE.init();
        // Preload targets as in the game, then let the actual loader discover,
        // match signatures and retransform them (not just a manual Advice weave).
        Class<?> drawerClass=Class.forName("viewpoint.SceneDrawer");
        WorldGenChunk.class.getDeclaredMethods();
        field(Class.forName("me.zed_0xff.zombie_buddy.Loader"),"g_instrumentation").set(null,RuntimeAgent.instrumentation);
        Class<?> engine=Class.forName("me.zed_0xff.zombie_buddy.PatchEngine");
        Method apply=engine.getDeclaredMethod("applyPatches",String.class,ClassLoader.class);apply.setAccessible(true);
        apply.invoke(null,"azasgenerator",RuntimeCheck.class.getClassLoader());
        if(args.length>2 && args[2].equals("director-first"))apply.invoke(null,"azakaela.directorscut",RuntimeCheck.class.getClassLoader());
        apply.invoke(null,"azasgeneratorhills",RuntimeCheck.class.getClassLoader());
        if(args.length>2 && args[2].equals("director-last"))apply.invoke(null,"azakaela.directorscut",RuntimeCheck.class.getClassLoader());
        var unsafe=(sun.misc.Unsafe)field(sun.misc.Unsafe.class,"theUnsafe").get(null);
        WorldGenChunk owner=(WorldGenChunk)unsafe.allocateInstance(WorldGenChunk.class);
        Map<String,Biome> palette=new HashMap<>();
        for(String key:Terrain.KEYS)palette.put(key,(Biome)unsafe.allocateInstance(Biome.class));
        for(int g=1;g<=6;g++)for(int v=0;v<7;v++)for(int f=0;f<3;f++)palette.put("aig2_"+g+"_"+v+"_"+f,(Biome)unsafe.allocateInstance(Biome.class));
        field(WorldGenChunk.class,"biomes").set(owner,palette);
        IsoWorld.instance.setMap(World.MAP);
        World.configureV2("12345","Trees=0.35\nTreeSpacing=4\nHills=24\nHillScale=128\nHillContrast=2.2\nHillRoughness=.25\nLots=false\nTownShape=2\nRoadEarthworks=true\nLotEarthworks=true");
        ForestCheck.run(unsafe);
        RuinCheck.run();
        MeshCheck.run();
        Method getBiome=WorldGenChunk.class.getDeclaredMethod("getBiome",int.class,int.class);getBiome.setAccessible(true);
        for(int x=32600;x<32700;x+=3)for(int y=32600;y<32700;y+=3)
            check(getBiome.invoke(owner,x,y)==palette.get(World.terrain.biomeKey(x,y)),"Loader did not replace native biome selection");
        HeightAtlas.usePrepared(HeightAtlas.build(World.terrain,32768,32768,null,()->false));
        SurfaceCheck.run();
        Frame frame=new Frame();frame.camX=frame.camY=32771;frame.eyeY=1.6f;
        Constructor<?> ctor=drawerClass.getDeclaredConstructor(Frame.class);ctor.setAccessible(true);Object drawer=ctor.newInstance(frame);
        float[] eye=(float[])field(drawerClass,"eye").get(drawer),dir=(float[])field(drawerClass,"dir").get(drawer);
        Method look=drawerClass.getDeclaredMethod("lookAlong");look.setAccessible(true);
        check(Heights.active(),"Hills unavailable in isolated native shader setup");
        float h=HeightAtlas.height(frame.camX,frame.camY);
        for(int i=0;i<3;i++){
            eye[0]=eye[2]=0;eye[1]=1.6f;dir[0]=0;dir[1]=0;dir[2]=-1;
            look.invoke(drawer);check(Math.abs(eye[1]-(1.6f+h))<.0001,"Final camera hook missing or cumulative");
        }
        // A Director's Cut / Overhead style detached shot, looking at the actor.
        frame.camX=32920;frame.camY=32820;eye[0]=12;eye[1]=9;eye[2]=8;
        float tx=-eye[0],ty=frame.eyeY-eye[1],tz=-eye[2],length=(float)Math.sqrt(tx*tx+ty*ty+tz*tz);
        dir[0]=tx/length;dir[1]=ty/length;dir[2]=tz/length;
        look.invoke(drawer);
        float distance=-eye[0]/dir[0];
        check(Math.abs(eye[1]+dir[1]*distance-frame.eyeY-HeightAtlas.height(frame.camX,frame.camY))<.0001,"Detached camera lost elevated actor");
        check(eye[1]>HeightAtlas.height(frame.camX-eye[0],frame.camY-eye[2]),"Camera under terrain");
        if(args.length>2){
            Class<?> shotClass=Class.forName("azakaela.directorscut.Director$Shot");
            Object shot=shotClass.getDeclaredConstructors()[0].newInstance((double)frame.camX+12,(double)frame.camY+8,9.0,(double)frame.camX,(double)frame.camY,1.6,0.0);
            Class<?> renderShot=Class.forName("azakaela.directorscut.Bridge$RenderShot");
            Constructor<?> rc=renderShot.getDeclaredConstructors()[0];rc.setAccessible(true);
            Map<Object,Object> frames=(Map<Object,Object>)field(Class.forName("azakaela.directorscut.Bridge"),"frames").get(null);
            frames.put(frame,rc.newInstance(shot,55.0,0L));
            viewpoint.input.FreeCam.active=false;
            check(viewpoint.input.FreeCam.view(frame,0,1.6f,0,eye,dir),"Installed Director's Cut camera did not run");
            look.invoke(drawer);distance=-eye[0]/dir[0];
            check(Math.abs(eye[1]+dir[1]*distance-1.6-HeightAtlas.height(frame.camX,frame.camY))<.0001,"Real Director's Cut camera lost elevated focus");
            frames.clear();
            CinematicCheck.run(frame,drawer,look,eye,dir,frames,rc,shotClass);
            System.out.println("PASS: installed Director's Cut camera + hills, load order "+args[2]);
        }
        IsoWorld.instance.setMap("Muldraugh, KY");eye[1]=1.6f;look.invoke(drawer);check(eye[1]==1.6f,"Unrelated map affected");
        System.out.println("PASS: real ZombieBuddy discovery and biome hook; shared native camera hook, detached focus, no accumulating lift, unrelated-map isolation");
    }
}
