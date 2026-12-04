package azasgenerator;
import me.zed_0xff.zombie_buddy.Patch;
import zombie.iso.worldgen.WorldGenChunk;
import zombie.iso.worldgen.biomes.IBiome;
@Patch(className="zombie.iso.worldgen.WorldGenChunk",methodName="getBiome")
public final class Patch_Biome {
    @Patch.OnEnter(skipOn=true) public static boolean enter(){return World.active();}
    @Patch.OnExit public static void exit(@Patch.This WorldGenChunk owner,@Patch.Argument(0) int x,@Patch.Argument(1) int y,@Patch.Return(readOnly=false) IBiome value){if(World.active())value=World.select(owner,x,y);}
}
