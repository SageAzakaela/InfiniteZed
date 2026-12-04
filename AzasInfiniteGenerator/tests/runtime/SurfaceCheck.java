package iwtest;
import azasgenerator.*;
import azasgeneratorhills.*;
import viewpoint.render.*;
import java.lang.reflect.*;
import java.util.Arrays;
public final class SurfaceCheck {
    private static Field field(Class<?> type,String name)throws Exception {Field f=type.getDeclaredField(name);f.setAccessible(true);return f;}
    private static void close(float actual,float expected,String why){if(Math.abs(actual-expected)>.0001)throw new AssertionError(why+": "+actual+" vs "+expected);}
    public static void run()throws Exception {
        SceneData scene=new SceneData();scene.originX=-32768;scene.originZ=-32768;
        float[] values=(float[])field(ModelDraws.class,"values").get(scene.models);
        field(ModelDraws.class,"count").setInt(scene.models,2);
        for(int i=0;i<2;i++)for(int at:new int[]{12,24,48}){values[i*60+at]=-20-i*4;values[i*60+at+1]=2+i;values[i*60+at+2]=-20;}
        scene.lightCount=scene.torchCount=scene.blobCount=1;
        scene.lights[0]=scene.torches[0]=scene.blobs[0]=-20;
        scene.lights[1]=scene.torches[1]=scene.blobs[1]=2;
        scene.lights[2]=scene.torches[2]=scene.blobs[2]=-20;
        float[] before=values.clone();float height=HeightAtlas.height(32788,32788);
        if(!Heights.active()||height<=0)throw new AssertionError("Scene fixture lacks active raised ground");
        for(int pass=0;pass<2;pass++){
            Heights.begin(scene);
            for(int i=0;i<2;i++)for(int at:new int[]{12,24,48})close(values[i*60+at+1],before[i*60+at+1]+HeightAtlas.height(32788+i*4,32788),"Model/current/previous/culling lift");
            close(scene.lights[1],2+height,"Light lift");close(scene.torches[1],2+height,"Torch lift");close(scene.blobs[1],2+height,"Contact shadow lift");
        }
        Heights.end();if(!Arrays.equals(values,before))throw new AssertionError("Scene values not restored after render");
        close(scene.lights[1],2,"Light restoration");close(scene.torches[1],2,"Torch restoration");close(scene.blobs[1],2,"Shadow restoration");
        var hit=new MousePick.Hit(null,32788,32788,3+height/2.4494895935058594,0,0,1);
        var unwarped=Heights.unwarp(hit);if(Math.abs(unwarped.z()-3)>.0001)throw new AssertionError("Upper-floor picking changed logical floor");
        System.out.println("PASS: native scene models, previous poses, culling bounds, lights and contact shadows lift once and restore; picking keeps the logical upper floor");
    }
}
