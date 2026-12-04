package iwtest;
import azasgenerator.*;
import zombie.iso.*;
import zombie.iso.objects.IsoTree;
import zombie.iso.sprite.IsoSprite;
import zombie.erosion.*;
import zombie.erosion.categories.*;
import java.nio.ByteBuffer;

/** Native tree ownership/growth. Only removal's unrelated world side effects are doubled. */
public final class ForestCheck {
    static void check(boolean b){if(!b)throw new AssertionError("Forest starting stages");}
    public static final class Removal {
        public static int remove(@net.bytebuddy.implementation.bind.annotation.This IsoGridSquare square,@net.bytebuddy.implementation.bind.annotation.Argument(0) IsoObject obj){
            int index=square.getObjects().indexOf(obj);square.getObjects().remove(obj);return index;
        }
    }
    public static void run(sun.misc.Unsafe unsafe)throws Exception {
        new net.bytebuddy.ByteBuddy().redefine(IsoGridSquare.class)
            .method(net.bytebuddy.matcher.ElementMatchers.named("RemoveTileObject").and(net.bytebuddy.matcher.ElementMatchers.takesArguments(IsoObject.class,boolean.class)))
            .intercept(net.bytebuddy.implementation.MethodDelegation.to(Removal.class)).make()
            .load(ForestCheck.class.getClassLoader(),net.bytebuddy.dynamic.loading.ClassReloadingStrategy.of(RuntimeAgent.instrumentation));
        float young=0,old=0;
        for(int age:new int[]{0,100}){
            var p=new ForestProfile(new Rules("TreeMinSize=1\nTreeMaxSize=5\nSaplingShare=0\nForestAge="+age));
            float mean=0;for(int i=1;i<=5;i++)mean+=i*p.weight(i);
            if(age==0)young=mean;else old=mean;
        }
        check(old>young+2);
        var uniform=new ForestProfile(new Rules("ForestAge=50\nForestAgeMix=0\nSaplingShare=.2"));
        check(Math.abs(uniform.weight(0)-.2f)<.00001&&Math.abs(uniform.weight(3)-.8f)<.00001);
        String[] names={"e_virginiapine_1_0","e_virginiapine_1_1","e_virginiapine_1_2","e_virginiapine_1_3","e_virginiapineJUMBO_1_0","e_virginiapineJUMBO_1_1","e_virginiapineJUMBOXL_1_0","e_virginiapineJUMBOXXL_1_0"};
        for(int stage=0;stage<8;stage++){
            IsoGridSquare square=new IsoGridSquare(null,null,32700,32700,0);square.getObjects().add(new IsoObject());
            IsoTree tree=new IsoTree();IsoSprite sprite=new IsoSprite();sprite.setName(names[stage]);tree.sprite=sprite;tree.setSquare(square);square.getObjects().add(tree);
            TreeGrowth.mark(square);check(square.getModData().rawget("AIGTreeStartStage")!=null);
            NatureTrees nativeTrees=new NatureTrees();nativeTrees.region=(ErosionRegions.Region)unsafe.allocateInstance(ErosionRegions.Region.class);
            ErosionData.Square erosion=new ErosionData.Square();
            check(nativeTrees.replaceExistingObject(square,erosion,new ErosionData.Chunk(),true,false));
            var data=erosion.regions.get(0);check(data.stage==stage);
            check(square.getModData().rawget("AIGTreeStartStage")==null);
            // Late exploration must not immediately age saplings and small trees.
            TreeGrowth.initialize(data,stage,900);
            var max=data.getClass().getDeclaredField("maxStage");var start=data.getClass().getDeclaredField("spawnTime");max.setAccessible(true);start.setAccessible(true);
            int nativeStage=Math.max(data.stage,Math.min(max.getInt(data),(int)Math.floor((900-start.getInt(data))/(60f/(max.getInt(data)+1)))));
            check(nativeStage==stage);
            ByteBuffer buffer=ByteBuffer.allocate(128);data.save(buffer);buffer.flip();
            var ctor=data.getClass().getDeclaredConstructor();ctor.setAccessible(true);var restored=(ErosionCategory.Data)ctor.newInstance();
            restored.regionId=buffer.get();restored.categoryId=buffer.get();restored.load(buffer,240);
            check(restored.stage==stage&&max.getInt(restored)==max.getInt(data)&&start.getInt(restored)==start.getInt(data));
        }
        // Existing unmarked squares must retain native behaviour.
        IsoWorld.instance.setMap("Muldraugh, KY");
        IsoGridSquare square=new IsoGridSquare(null,null,32700,32700,0);square.getModData().rawset("AIGTreeStartStage",1.0);
        TreeGrowth.preserve(square,new ErosionData.Square(),false);check(square.getModData().rawget("AIGTreeStartStage")!=null);
        IsoWorld.instance.setMap(World.MAP);
        System.out.println("PASS: forest age bias, uniform mix, actual loaded tree-ownership hook for all eight stages, late-exploration growth and native save/load; unrelated maps untouched");
    }
}
