package azasgeneratorhills;
import azasgenerator.*;
import java.nio.FloatBuffer;
import org.lwjgl.BufferUtils;
import viewpoint.platform.GlProgram;

/** Reuse two small buffers; shader reloads receive the current immutable drawing too. */
public final class PaintUniforms {
    private static final FloatBuffer A=BufferUtils.createFloatBuffer(256),B=BufferUtils.createFloatBuffer(256);
    private static Terrain previous;private static int count;
    public static void apply(GlProgram p,Terrain t){
        if(t!=previous){A.clear();B.clear();count=0;if(t instanceof Landscape l)for(var h:l.design.lifts){if(l.localTerrain&&h.b()[2]<0)continue;A.put(h.a());B.put(h.b());count++;}A.flip();B.flip();previous=t;}
        p.setInt("aigPaintCount",count);if(count>0){p.setVec4s("aigPaintA[0]",A);p.setVec4s("aigPaintB[0]",B);}
    }
}
