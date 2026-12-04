package azasgenerator;
import java.util.Arrays;
import me.zed_0xff.zombie_buddy.Patch;
import zombie.iso.worldgen.maps.BiomeMap;
@Patch(className="zombie.iso.worldgen.maps.BiomeMap",methodName="getCell")
public final class Patch_AnimalZones {
 @Patch.OnEnter(skipOn=true) public static boolean enter(@Patch.Argument(2) BiomeMap.Type type){return World.active() && type==BiomeMap.Type.ZONE;}
 @Patch.OnExit public static void exit(@Patch.Argument(0) int cx,@Patch.Argument(1) int cy,@Patch.Argument(2) BiomeMap.Type type,@Patch.Return(readOnly=false) int[] result){
  if(World.active() && type==BiomeMap.Type.ZONE){result=new int[256*256];for(int y=0;y<256;y+=8)for(int x=0;x<256;x+=8){int code=World.zoneIndex(cx*256+x+4,cy*256+y+4);for(int dy=0;dy<8;dy++)Arrays.fill(result,(y+dy)*256+x,(y+dy)*256+x+8,code);}}
 }
}
