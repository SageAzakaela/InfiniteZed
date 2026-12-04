package azasgenerator;
import java.lang.reflect.Field;
import zombie.iso.IsoGridSquare;
import zombie.iso.objects.IsoTree;
import zombie.erosion.ErosionData;
import zombie.erosion.ErosionMain;
import zombie.erosion.categories.ErosionCategory;

/** Retain newly generated stages when native erosion takes ownership of trees. */
public final class TreeGrowth {
    private static final String START="AIGTreeStartStage";
    private static final Class<?> dataType;
    private static final Field maxStage,spawnTime;
    static {try{dataType=Class.forName("zombie.erosion.categories.NatureTrees$CategoryData");maxStage=dataType.getDeclaredField("maxStage");spawnTime=dataType.getDeclaredField("spawnTime");maxStage.setAccessible(true);spawnTime.setAccessible(true);}catch(Exception e){throw new ExceptionInInitializerError(e);}}
    public static int stage(String sprite){
        if(sprite==null||!sprite.startsWith("e_")||!sprite.contains("_1_"))return -1;
        try {int index=Integer.parseInt(sprite.substring(sprite.lastIndexOf('_')+1));
            if(sprite.contains("JUMBOXXL_"))return 7;if(sprite.contains("JUMBOXL_"))return 6;
            if(sprite.contains("JUMBO_"))return 4+index%2;
            return index%4;
        }catch(NumberFormatException e){return -1;}
    }
    public static void mark(IsoGridSquare square){
        IsoTree tree=square.getTree();if(tree==null||tree.getSprite()==null)return;
        int stage=stage(tree.getSprite().getName());if(stage>=0)square.getModData().rawset(START,(double)stage);
    }
    public static void preserve(IsoGridSquare square,ErosionData.Square erosion,boolean replaced){
        if(!World.active()||!(World.terrain instanceof Landscape))return;
        Object start=square.getModData().rawget(START);if(!(start instanceof Number n))return;
        square.getModData().rawset(START,null);
        if(!replaced)return;
        for(ErosionCategory.Data data:erosion.regions)if(dataType.isInstance(data)){
            initialize(data,n.intValue(),ErosionMain.getInstance()==null?0:ErosionMain.getInstance().getEtick());return;
        }
    }
    public static void initialize(ErosionCategory.Data data,int stage,int tick){
        if(!dataType.isInstance(data)||stage<0||stage>7)return;
        try {
            data.stage=stage;
            int max=Math.max(stage,maxStage.getInt(data));maxStage.setInt(data,max);
            // Native trees use a 60-tick growth cycle. Start at the selected age,
            // not at the world's apocalypse age; preserve native seasonal growth.
            int start=tick-(int)Math.ceil(stage*60.0/(max+1));
            spawnTime.setInt(data,Math.max(Short.MIN_VALUE,Math.min(Short.MAX_VALUE,start)));
        }catch(IllegalAccessException e){throw new IllegalStateException("Wilderness tree growth layout changed",e);}
    }
}
