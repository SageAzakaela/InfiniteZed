package azasgenerator;
import java.util.*;

public final class LocalTerrainTest {
    private static int checks;
    private static void check(boolean ok,String message){checks++;if(!ok)throw new AssertionError(message);}
    private static final String BASE="LocalTerrain=true\nHillModel=2\nHills=12\nHillScale=320\nHillContrast=1.4\nHillRoughness=.1\nHillRidges=.4\nHillValleys=.4\nTowns=false\nLots=false\nRoads=false\nWater=.25\nRoadEarthworks=true";
    public static void run(){
        Landscape lakes=new Landscape("local basins",new Rules(BASE));Set<Integer> levels=new HashSet<>();int wet=0;float maxCut=0,maxSlope=0;
        for(int y=29000;y<31500;y+=8)for(int x=29000;x<31500;x+=8){
            float h=lakes.surveyHeight(x,y),raw=lakes.backgroundHeight(x,y);maxCut=Math.max(maxCut,Math.abs(h-raw));
            maxSlope=Math.max(maxSlope,Math.abs(h-lakes.surveyHeight(x+1,y)));
            check(Float.isFinite(h)&&Math.abs(h-raw)<3.001,"shallow cut budget");
            if(lakes.surveyGround(x,y)==0){wet++;float plane=lakes.waterLevel(x+.5f,y+.5f);levels.add(Math.round(plane*100));
                for(int dy=0;dy<=1;dy++)for(int dx=0;dx<=1;dx++)check(Math.abs(lakes.surveyHeight(x+dx,y+dy)-plane)<.00002,"flat water corners");
            }
        }
        check(wet>100&&levels.size()>5,"multiple local lakes at different elevations");check(maxSlope<.3,"gentle default banks");
        Landscape road=new Landscape("road cross section",new Rules(BASE+"\nWater=0\nDesign1=r,1,6,100,0,0,0,30000,30000,30600,30000"));
        float lo=100,hi=-100,cut=0;
        for(int x=30040;x<=30560;x++){
            float center=road.height(x,30000);lo=Math.min(lo,center);hi=Math.max(hi,center);
            cut=Math.max(cut,Math.abs(center-road.backgroundHeight(x,30000)));
            for(int dy=-6;dy<=6;dy++)check(Math.abs(road.height(x,30000+dy)-center)<.00002,"level road cross section");
            check(Math.abs(road.height(x+.01f,30000)-road.height(x-.01f,30000))<.01,"road profile continuity");
        }
        check(hi-lo>.15,"road follows longitudinal terrain");check(cut<.35,"road follows nearby ground");
        Landscape diagonal=new Landscape("diagonal cross section",new Rules(BASE+"\nWater=0\nDesign1=r,3,6,100,0,0,0,30000,30000,30600,30600"));
        for(int q=40;q<560;q+=3){float x=30000+q,y=x,h=diagonal.height(x,y);for(int d=-4;d<=4;d++)check(Math.abs(diagonal.height(x+d,y-d)-h)<.00003,"diagonal road width");}
        Landscape painted=new Landscape("painted ponds",new Rules(BASE+"\nWater=0\nDesign1=g,0,20,100,0,0,0,30100,30100,30150,30100;g,0,20,100,0,0,0,30700,30600,30750,30600"));
        check(painted.surveyGround(30120,30100)==0&&painted.surveyGround(30720,30600)==0,"painted local ponds");
        check(Math.abs(painted.waterLevel(30120,30100)-painted.waterLevel(30720,30600))>.01,"painted bodies independent");
        Landscape joined=new Landscape("painted ponds",new Rules(BASE+"\nWater=0\nDesign1=g,0,20,100,0,0,0,30100,30100,30150,30100;g,0,20,100,0,0,0,30150,30100,30200,30100"));
        check(joined.waterLevel(30120,30100)==joined.waterLevel(30180,30100),"touching painted strokes share one plane");
        Landscape causeway=new Landscape("painted ponds",new Rules(BASE+"\nWater=0\nDesign1=g,0,20,100,0,0,0,30100,30100,30150,30100;r,1,4,100,0,0,0,30050,30100,30200,30100"));
        for(int x=30105;x<30145;x++){check(causeway.ground(x,30100)!=0,"road fills crossing");check(causeway.height(x,30100)>causeway.waterLevel(x,30100),"road above local water");}
        Landscape flat=new Landscape(causeway.seed,new Rules(causeway.rules.encoded()+"\nHills=0"));
        check(flat.height(30120,30100)==0,"zero relief stays flat even on a causeway");
        Landscape again=new Landscape("local basins",new Rules(BASE));
        for(int i=1000;i>=0;i--){int x=29000+(i*173)%2500,y=29000+(i*97)%2500;check(lakes.surveyHeight(x,y)==again.surveyHeight(x,y),"lake order independence");}
        float worstSeam=0;
        for(int style=1;style<=2;style++){
            Landscape network=new Landscape("local network",new Rules(BASE+"\nRoads=true\nRoadStyle="+style+"\nTowns=true\nTownShape=2\nTownLinkStyle=2\nCompactTownReservations=true"));
            for(int y=32000;y<34048;y+=16)for(int x=32000;x<34048;x+=32){
                float jump=Math.max(Math.abs(network.height(x-.001f,y)-network.height(x+.001f,y)),Math.abs(network.height(x,y-.001f)-network.height(x,y+.001f)));
                worstSeam=Math.max(worstSeam,jump);check(jump<.035,"local road bucket continuity: "+x+","+y+" = "+jump);
            }
        }
        System.out.println("PASS: "+checks+" local terrain checks; wet samples="+wet+", distinct planes="+levels.size()+", max cut="+maxCut+", max sampled bank grade="+maxSlope+", road cut="+cut);
        System.out.println("PASS: local network maximum bucket seam="+worstSeam);
    }
}
