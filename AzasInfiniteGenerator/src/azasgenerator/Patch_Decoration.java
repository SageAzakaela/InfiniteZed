package azasgenerator;
import me.zed_0xff.zombie_buddy.Patch;
import zombie.iso.*;
@Patch(className="zombie.iso.worldgen.WorldGenChunk",methodName="genRandomTiles")
public final class Patch_Decoration {
    @Patch.OnExit public static void exit(@Patch.Argument(0) IsoCell cell,@Patch.Argument(2) IsoChunk chunk,@Patch.Argument(3) int x,@Patch.Argument(4) int y,@Patch.Argument(9) IsoGridSquare square,@Patch.Argument(10) int z){Decoration.apply(cell,chunk,square,x,y,z);}
}
