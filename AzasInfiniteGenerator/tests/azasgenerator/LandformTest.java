package azasgenerator;

import java.util.Random;
import org.json.JSONObject;

public final class LandformTest {
    static int checks;
    static void check(boolean b,String why){checks++;if(!b)throw new AssertionError(why);}
    public static void run(){
        String base="Towns=false\nLots=false\nRoads=false\nHillModel=2\nHills=80\nHillScale=128\nWater=.25";
        Landscape t=new Landscape("landform checks",new Rules(base)),same=new Landscape(t.seed,new Rules(base));
        Random rng=new Random(623);int water=0;float min=100,max=-100;
        for(int i=0;i<6000;i++){
            float x=rng.nextFloat()*64255,y=rng.nextFloat()*64255,h=t.surveyHeight(x,y);
            check(Float.isFinite(h)&&h>=0&&h<=t.amplitude,"Landform outside finite height range");
            check(h==same.surveyHeight(x,y),"Traversal/order changed landform");
            check(Math.abs(h-t.surveyHeight(x+.02f,y))<.12f&&Math.abs(h-t.surveyHeight(x,y+.02f))<.12f,"Landform seam or discontinuity");
            min=Math.min(min,h);max=Math.max(max,h);
            int ix=(int)x,iy=(int)y;
            if(t.ground(ix,iy)==0){water++;for(float[] d:new float[][]{{0,0},{1,0},{0,1},{1,1}})check(Math.abs(t.surveyHeight(ix+d[0],iy+d[1])-t.amplitude*t.lakeThreshold)<.00001,"Landform water slopes");}
        }
        check(max-min>20&&water>5,"Landform lacks relief or water basins");
        // Piece boundaries and spawn blends remain continuous at sub-tile scale.
        for(int x=0;x<=64200;x+=256)for(int y:new int[]{0,256,32000,32771,64255}){
            check(Math.abs(t.surveyHeight(x-.002f,y+.3f)-t.surveyHeight(x+.002f,y+.3f))<.025,"Chunk-edge height seam");
        }
        Landscape legacy=new Landscape(t.seed,new Rules(base+"\nHillModel=1")),absent=new Landscape(t.seed,new Rules(base.replace("HillModel=2\n","")));
        for(int i=0;i<500;i++){float x=rng.nextFloat()*64255,y=rng.nextFloat()*64255;check(legacy.surveyHeight(x,y)==absent.surveyHeight(x,y),"Missing old model changed heights");}
        Landscape flat=new Landscape(t.seed,new Rules(base+"\nHills=0"));check(flat.height(30000,30000)==0,"Disabled relief still lifts terrain");
        for(String key:new String[]{"HillRidges","HillValleys","HillMeander"}){
            Landscape off=new Landscape(t.seed,new Rules(base+"\n"+key+"=0")),on=new Landscape(t.seed,new Rules(base+"\n"+key+"=1"));
            float difference=0;for(int i=0;i<100;i++)difference+=Math.abs(off.surveyHeight(30000+i*13,31000+i*3)-on.surveyHeight(30000+i*13,31000+i*3));
            check(difference>5,key+" has no effect");
        }
        // Import/export cannot silently opt old recipes into the new model.
        JSONObject old=new JSONObject(Presets.export(t.seed,"Hills=80"));check(old.getJSONObject("settings").getString("HillModel").equals("1"),"Old export adopted new terrain");
        old.getJSONObject("settings").remove("HillModel");String imported=Presets.importData(old.toString());
        check(new Rules(imported).integer("HillModel",0,0,2)==1,"Old preset import adopted new terrain");
        String modern=Presets.importData(Presets.export(t.seed,base));check(new Rules(modern).integer("HillModel",0,0,2)==2,"Modern preset lost model");
        System.out.println("PASS: "+checks+" landform checks: bounds, determinism, continuous seams, level water, effective controls and old-recipe preservation.");
    }
}
