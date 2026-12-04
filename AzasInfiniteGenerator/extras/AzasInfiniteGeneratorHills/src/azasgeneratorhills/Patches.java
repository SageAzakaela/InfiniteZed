package azasgeneratorhills;
import me.zed_0xff.zombie_buddy.Patch;
import viewpoint.platform.GlProgram;
import viewpoint.render.SceneData;
import viewpoint.render.MousePick;
public final class Patches {
    @Patch(className="viewpoint.world.FloorSpans",methodName="rectangles")
    public static final class FloorGrid {
        // This loader infers @Argument array types as their component types;
        // AllArguments avoids silently missing the native array signature.
        @Patch.OnExit public static void exit(@Patch.AllArguments Object[] args,@Patch.Return(readOnly=false) int count){if(FloorMesh.enabled())count=FloorMesh.tiles((boolean[])args[0],(int[])args[2]);}
    }
    @Patch(className="viewpoint.far.FarMesher",methodName="boxes")
    public static final class FarFloorGrid {
        @Patch.OnExit public static void exit(@Patch.Return(readOnly=false) java.nio.FloatBuffer mesh){mesh=FloorMesh.far(mesh);}
    }
    @Patch(className="viewpoint.platform.Shaders",methodName="read")
    public static final class Shader { @Patch.OnExit public static void exit(@Patch.Argument(0) String path,@Patch.Return(readOnly=false) String result){result=Shaders.inject(path,result);} }
    @Patch(className="viewpoint.platform.GlProgram",methodName="use")
    public static final class Uniform { @Patch.OnExit public static void exit(@Patch.This GlProgram p){Heights.uniform(p);} }
    // Each chosen camera builds its view here, including intermediate hand and
    // culling views. Heights keeps corrections independent across those passes
    // and recognises the final Director's Cut shot from its frame snapshot.
    @Patch(className="viewpoint.SceneDrawer",methodName="lookAlong")
    public static final class Camera { @Patch.OnEnter public static void enter(@Patch.This Object drawer){Heights.camera(drawer);} }
    @Patch(className="viewpoint.render.WorldRenderer",methodName="begin")
    public static final class Begin {
        @Patch.OnEnter public static void enter(@Patch.Argument(0) SceneData scene){Heights.begin(scene);}
        @Patch.OnExit(onThrowable=Throwable.class) public static void exit(@Patch.Return boolean ok,@Patch.Thrown Throwable error){if(!ok || error!=null)Heights.end();}
    }
    @Patch(className="viewpoint.render.WorldRenderer",methodName="finish")
    public static final class Finish { @Patch.OnExit(onThrowable=Throwable.class) public static void exit(){Heights.end();} }
    @Patch(className="viewpoint.render.MousePick",methodName="publish")
    public static final class Pick { @Patch.OnEnter public static void enter(@Patch.Argument(value=0,readOnly=false) MousePick.Hit hit){hit=Heights.unwarp(hit);} }
}
