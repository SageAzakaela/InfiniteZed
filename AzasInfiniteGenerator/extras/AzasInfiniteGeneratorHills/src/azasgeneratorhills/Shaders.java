package azasgeneratorhills;
import java.nio.charset.StandardCharsets;
/** Small original injections, never a redistributed copy of Viewpoint's shaders. */
public final class Shaders {
    public static volatile boolean failed;
    private static final String FIELD;
    static {try(var in=Shaders.class.getResourceAsStream("height.glsl")){FIELD=new String(in.readAllBytes(),StandardCharsets.UTF_8);}catch(Exception e){throw new ExceptionInInitializerError(e);}}
    public static String inject(String path,String source){
        if(source==null || source.contains("#define AIG_HEIGHT_FIELD"))return source;
        String code=source;
        switch(path){
        case "lib/mesh_vertex.glsl":
            code=replace(code,"v.pos = v.pos + v.mesh.xyz;","v.pos = v.pos + v.mesh.xyz;\n  vec2 aigAt=v.pos.xz;\n  if ((v.flags & FLAG_ROOTED)!=0 && (v.flags & (FLAG_SOLID_FLOOR | FLAG_WATER))==0 && uPlants==0) aigAt=v.mesh.xz-vec2(float((v.flags>>ROOT_X_SHIFT)&255)+0.5,float((v.flags>>ROOT_Y_SHIFT)&255)+0.5);\n  if(uPlants!=0) { int aigT=(gl_VertexID/PLANT_VERTICES)*PLANT_TEXELS; aigAt=v.mesh.xz+vec2(texelFetch(uPlantSlots,aigT).x,texelFetch(uPlantSlots,aigT+1).x); }\n  v.normal=aigNormal(v.normal,aigAt);\n  v.pos.y += aigLift(aigAt);");break;
        case "far.vert":code=replace(code,"vPos = pos;","pos.y+=aigLift(pos.xz);\n  vPos = pos;");break;
        case "far_tree.vert":code=replace(code,"vKeep = clamp(","foot.y+=aigLift(foot.xz);\n  vKeep = clamp(");break;
        case "far_shell.vert":code=replace(code,"vPos = aPos + aOrigin.xyz;","vPos = aPos + aOrigin.xyz;\n  vec2 aigAt=vPos.xz;\n  if((aFlags & FLAG_ROOTED)!=0 && (aFlags & (FLAG_SOLID_FLOOR | FLAG_WATER))==0) aigAt=aOrigin.xz-vec2(float((aFlags>>ROOT_X_SHIFT)&255)+0.5,float((aFlags>>ROOT_Y_SHIFT)&255)+0.5);\n  vNormal=aigNormal(vNormal,aigAt); vPos.y+=aigLift(aigAt);");break;
        case "far_lamp.vert":code=replace(code,"float d = length(centre - uEye);","centre.y+=aigLift(centre.xz);\n  float d = length(centre - uEye);");break;
        default:return source;
        }
        if(code.equals(source))return source;
        int after=code.startsWith("#version")?code.indexOf('\n')+1:0;
        return code.substring(0,after)+FIELD+"\n"+code.substring(after);
    }
    private static String replace(String src,String marker,String text){if(!src.contains(marker)){failed=true;System.out.println("[Aza Infinite Generator] Unsupported Viewpoint shader layout; hills disabled: "+marker);return src;}return src.replace(marker,text);}
}
