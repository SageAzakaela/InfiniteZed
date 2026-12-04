package azasgenerator;
import me.zed_0xff.zombie_buddy.Patch;
import zombie.iso.IsoGridSquare;
import zombie.erosion.ErosionData;
@Patch(className="zombie.erosion.categories.NatureTrees",methodName="replaceExistingObject")
public final class Patch_TreeGrowth {
    @Patch.OnExit public static void exit(@Patch.Argument(0) IsoGridSquare square,@Patch.Argument(1) ErosionData.Square erosion,@Patch.Return boolean replaced){TreeGrowth.preserve(square,erosion,replaced);}
}
