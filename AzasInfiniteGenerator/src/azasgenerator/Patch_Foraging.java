package azasgenerator;
import java.util.Arrays;
import me.zed_0xff.zombie_buddy.Patch;
import zombie.iso.worldgen.maps.BiomeMap;
@Patch(className="zombie.iso.worldgen.maps.BiomeMap",methodName="getZones")
public final class Patch_Foraging {
    @Patch.OnEnter(skipOn=true) public static boolean enter(@Patch.Argument(2) BiomeMap.Type type){return World.active() && type==BiomeMap.Type.ZONE;}
    @Patch.OnExit public static void exit(@Patch.Argument(0) int x,@Patch.Argument(1) int y,@Patch.Argument(2) BiomeMap.Type type,@Patch.Return(readOnly=false) int[] result){
        if(World.active() && type==BiomeMap.Type.ZONE){
            // Native zone palette: water, pine, birch, maple/mixed and open land.
            int code=World.zoneIndex(x*8+4,y*8+4);
            result=new int[64];Arrays.fill(result,code);
        }
    }
}
