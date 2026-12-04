package azasgenerator;

import java.util.*;

public final class ConstructionTest {
    static int checks;
    static void check(boolean b,String why){checks++;if(!b)throw new AssertionError(why);}
    public static void run(){
        String options="Towns=true\nTownShape=2\nTownFrequency=1\nTownSizeMin=2\nTownSizeMax=2\nLots=false\nRoads=false";
        Landscape t=new Landscape("12345",new Rules(options));int o=Commons.ORIGIN;
        BlockLayout layout=new BlockLayout("12345",new Rules(options));Set<Long> cells=new HashSet<>();int area=0;
        for(int y=o;y<o+512;y+=8)for(int x=o;x<o+512;x+=8){
            var b=layout.at(x,y);boolean town=t.commons.town(x,y);
            check(town==t.commons.town(b.x(),b.y())&&town==t.commons.town(b.x()+b.w()-1,b.y()+b.h()-1),"Town edge cuts a block");
            if(town){area++;cells.add(Catalog.key(x,y));}
        }
        check(area>100&&area<4096&&t.commons.town(o,o),"Irregular city must keep spawn and leave natural edge blocks");
        Set<Long> visited=new HashSet<>();ArrayDeque<int[]> q=new ArrayDeque<>();q.add(new int[]{o,o});
        while(!q.isEmpty()){var p=q.remove();long k=Catalog.key(p[0],p[1]);if(!cells.contains(k)||!visited.add(k))continue;for(int[] d:new int[][]{{8,0},{-8,0},{0,8},{0,-8}})q.add(new int[]{p[0]+d[0],p[1]+d[1]});}
        check(visited.size()==cells.size(),"Town has disconnected islands");
        Landscape same=new Landscape("12345",new Rules(options));Random r=new Random(831);
        for(int i=0;i<2000;i++){int x=r.nextInt(64256),y=r.nextInt(64256);check(t.commons.town(x,y)==same.commons.town(x,y),"Ownership changes with cache/visit order");}
        for(int spacing=4;spacing<=16;spacing++){Landscape edge=new Landscape("edge",new Rules(options+"\nTownSpacing="+spacing));for(int x:new int[]{0,1,64254,64255})for(int y:new int[]{0,1,64254,64255})edge.commons.town(x,y);}

        String base="Towns=false\nLots=false\nRoads=false\nHills=96\nWater=.4\nDarkThreshold=.5\nDesign1=g,0,36,100,0,255,50,32000,32000,32120,32000;r,3,3,40,100,255,50,32000,32000,32120,32000;";
        Landscape raw=new Landscape("roadworks",new Rules(base)),built=new Landscape("roadworks",new Rules(base+"\nRoadEarthworks=true\nRoadShoulder=2"));
        int water=0;
        for(int x=32000;x<=32120;x++){
            if(raw.ground(x,32000)==0)water++;
            check(built.road(x,32000)&&built.ground(x,32000)!=0,"Constructed painted road has a water gap");
            check(built.vegetation(x,32003,built.ground(x,32003))==0,"Vegetation left on prepared shoulder");
            check(Math.abs(built.height(x+.02f,32000)-built.height(x-.02f,32000))<.025,"Roadbed seam");
            check(Math.abs(built.construction.roadHeight(x+1,32000)-built.construction.roadHeight(x,32000))<=.2501,"Road grade exceeds maximum");
        }
        check(water>100,"Fixture lacks water obstruction");
        for(int y=31980;y<=32020;y++)for(int x=32000;x<=32120;x+=3)if(built.ground(x,y)==0)
            for(float[] p:new float[][]{{0,0},{1,0},{0,1},{1,1}})check(Math.abs(built.height(x+p[0],y+p[1])-built.amplitude*built.lakeThreshold)<.00002,"Road embankment leaves sloping water");
        check(built.ground(32040,32025)==raw.ground(32040,32025)&&built.height(32040,32025)==raw.height(32040,32025),"Earthworks escape their blend footprint");
        check(built.floorSprite(32050,32000)!=null&&built.floorSprite(32050,32003)!=null,"Prepared road or shoulder lacks native floor");

        String drawing="l,0,8,100,0,255,5,32180,32000,32204,32000,32204,32024,32180,32024;";
        Landscape site=new Landscape("pads",new Rules("Towns=false\nRoads=false\nLots=false\nHills=48\nLotEarthworks=true\nDesign1="+drawing));
        float level=site.height(32190,32010);
        for(int y=32000;y<=32024;y++)for(int x=32180;x<=32204;x++){
            check(site.ground(x,y)!=0&&site.vegetation(x,y,site.ground(x,y))==0,"Lot pad not dry/clear");
            check(Math.abs(site.height(x,y)-level)<.00001,"Lot foundation is not level");
        }
        check(level>site.amplitude*site.lakeThreshold,"Prepared lot remains below the water plane");
        String wet="Towns=false\nRoads=false\nLots=true\nSettlements=1\nSettlementSpacing=256\nSettlementLots=4\nLevelWater=false\nWater=.65\nDarkThreshold=.7\nTerrainLayers=0|0|60|4|0.5|2|0|99|0";
        Landscape refused=new Landscape("fill",new Rules(wet)),filled=new Landscape("fill",new Rules(wet+"\nLotEarthworks=true\nRoadEarthworks=true"));
        var region=filled.lots.regionAt(30128,30128);
        check(refused.lots.regionAt(30128,30128).plots().isEmpty()&&region.plots().isEmpty(),"Old settings revived automatic ruins");
        check(!filled.road(region.cx(),region.cy()),"Retired settlement left an access road");
        Landscape grading=new Landscape("slope",new Rules("Towns=false\nLots=false\nHills=96\nRoadEarthworks=true\nRoadMaxSlope=5\nRoadPlanner=2\nRoadMaxCost=.5\nRoadSpacing=256"));
        int paved=0;for(int y=30000;y<30256;y+=4)for(int x=30000;x<30256;x+=4){if(grading.road(x,y)){paved++;check(grading.ground(x,y)!=0,"Road lost during final terrain pass");}check(Math.abs(grading.construction.roadHeight(x+1,y+1)-grading.construction.roadHeight(x,y))<=.071,"Diagonal road grade too steep");}
        check(paved>30,"Earthwork fallback failed to construct routes after survey rejection");
        // The smallest permitted sidewalk must still keep every parcel planar.
        for(boolean prepare:new boolean[]{false,true})for(int walk=1;walk<=4;walk++){
            Landscape town=new Landscape("level town",new Rules(options+"\nHills=96\nHillScale=64\nTown_SidewalkWidth="+walk+"\nLotEarthworks="+prepare+"\nRoadEarthworks="+prepare));
            for(int y=o;y<o+512;y+=64)for(int x=o;x<o+512;x+=64){
                if(!town.commons.town(x,y))continue;var b=town.commons.blockAt(x,y);float target=town.construction.roadHeight(b.x()+b.w()*.5f,b.y()+b.h()*.5f);
                for(int yy=b.y()+6+walk;yy<=b.y()+b.h()-walk;yy+=7)for(int xx=b.x()+6+walk;xx<=b.x()+b.w()-walk;xx+=7)
                    check(Math.abs(town.construction.visualHeight(xx,yy)-target)<.00003,"Terrain blending bends a town interior");
                if(!prepare)check(town.height(x+.5f,y+.5f)==town.surveyHeight(x+.5f,y+.5f),"Visual foundation changes an old save's planning field");
            }
        }
        Landscape border=new Landscape("town banks",new Rules(options+"\nHills=96\nHillScale=64\nRoadEarthworks=true\nLotEarthworks=true\nEarthworkBlend=24"));
        for(int y=o-24;y<o+536;y+=8)for(int x=o-24;x<o+536;x+=8){
            check(Math.abs(border.height(x+.003f,y+.25f)-border.height(x-.003f,y+.25f))<.08,"Discontinuous town-edge grading");
            check(Math.abs(border.height(x+.25f,y+.003f)-border.height(x+.25f,y-.003f))<.08,"Discontinuous town-edge grading Y");
            if(border.ground(x,y)==0)for(float[] p:new float[][]{{0,0},{1,0},{0,1},{1,1}})
                check(Math.abs(border.height(x+p[0],y+p[1])-border.amplitude*border.lakeThreshold)<.00003,"Town bank leaves sloping water");
        }
        System.out.println("PASS: "+checks+" construction assertions: whole connected town blocks, world bounds, dry roads/shoulders, grade limits, authored lot pads, retired ruins and survey fallback");
    }
}

