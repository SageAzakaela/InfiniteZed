package azasgenerator;
public final class ForestNeighborhoodTest {
    private static int checks;
    private static void check(boolean ok,String message){checks++;if(!ok)throw new AssertionError(message);}
    public static void run(){
        int defaultCount=0,defaultPairs=0;float minimum=1,maximum=0;
        for(int cap=0;cap<=3;cap++){
            ForestNeighborhood forest=new ForestNeighborhood(8917,new Rules("TreeNeighbors="+cap+"\nForestPatchiness=.7"));
            int count=0,pairs=0;
            for(int region=0;region<16;region++){
                int local=0,ox=30000+region*191,oy=31000+region*271;
                for(int y=oy;y<oy+64;y++)for(int x=ox;x<ox+64;x++)if(forest.accepts(x,y)){
                    int neighbors=(forest.accepts(x-1,y)?1:0)+(forest.accepts(x+1,y)?1:0)+(forest.accepts(x,y-1)?1:0)+(forest.accepts(x,y+1)?1:0);
                    check(neighbors<=cap,"cardinal enclosure limit");if(neighbors>0)pairs++;count++;local++;
                }
                if(cap==2){minimum=Math.min(minimum,local/4096f);maximum=Math.max(maximum,local/4096f);}
            }
            check(count>3000,"not an empty forest");if(cap>0)check(pairs>count*.08,"adjacent trunks allowed");
            if(cap==2){defaultCount=count;defaultPairs=pairs;}
        }
        check(maximum-minimum>.12,"regional density variation");
        Landscape a=new Landscape("forest order",new Rules("TreeLayout=2\nTreeNeighbors=2\nTowns=false\nLots=false"));
        Landscape b=new Landscape("forest order",new Rules("TreeLayout=2\nTreeNeighbors=2\nTreeSpacing=6\nTowns=false\nLots=false"));
        for(int i=3000;i>=0;i--){int x=30000+(i*73)%512,y=32000+(i*97)%512;check(a.treeSlot(x,y)==b.treeSlot(x,y),"no old spacing bubble or order dependence");}
        Landscape zero=new Landscape("no trees",new Rules("TreeLayout=2\nTrees=0"));check(!zero.treeSlot(30000,30000),"tree disable");
        var old=new org.json.JSONObject(Presets.export("old","Hills=48"));
        check(old.getJSONObject("settings").getString("TreeLayout").equals("1")&&old.getJSONObject("settings").getString("LocalTerrain").equals("false"),"old recipe export");
        old.getJSONObject("settings").remove("TreeLayout");old.getJSONObject("settings").remove("LocalTerrain");
        Rules imported=new Rules(Presets.importData(old.toString()));
        check(imported.integer("TreeLayout",0,0,2)==1&&!imported.on("LocalTerrain",true),"old preset import");
        Rules modern=new Rules(Presets.importData(Presets.export("modern","TreeLayout=2\nLocalTerrain=true")));
        check(modern.integer("TreeLayout",0,0,2)==2&&modern.on("LocalTerrain",false),"new preset retains choices");
        System.out.println("PASS: "+checks+" forest neighborhood checks; default candidates="+defaultCount+"/65536, candidates with neighbors="+defaultPairs+", regional coverage="+minimum+".."+maximum);
    }
}
