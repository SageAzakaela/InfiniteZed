package azasgenerator;

import java.util.*;
public final class HamletsTest {
    static int checks;
    static void check(boolean value,String message){checks++;if(!value)throw new AssertionError(message);}
    public static void run(){
        int sites=0;
        for(int style=1;style<=2;style++){
            String rules="Hamlets=true\nHamletFrequency=1\nTowns=true\nTownConnections=true\nTownLinkStyle="+style+"\nWater=0\nHills=0\nLotEarthworks=true\nRoadEarthworks=true\nLocalTerrain=true\nTownShape=2";
            Landscape t=new Landscape("hamlet-fixture",new Rules(rules)),same=new Landscape("hamlet-fixture",new Rules(rules));
            List<BlockLayout.Block> selected=new ArrayList<>();
            for(int y=-3;y<=3;y++)for(int x=-3;x<=3;x++)selected.addAll(t.commons.hamletSites(x,y));
            check(selected.size()>20,"Too few eligible roadside sites");sites+=selected.size();
            Collections.reverse(selected);
            for(var b:selected){
                check(!t.commons.city(b.x(),b.y()),"Hamlet overlaps town");
                check(t.commons.available(b),"Hamlet overlaps authored reservation");
                boolean road=false;float h=t.construction.visualHeight(b.x()+b.w()/2,b.y()+b.h()/2);
                for(int y=b.y();y<b.y()+b.h();y+=4)for(int x=b.x();x<b.x()+b.w();x+=4){
                    check(t.commons.hamlet(x,y)&&t.commons.town(x,y),"Partial native hamlet ownership");
                    check(same.commons.hamlet(x,y),"Hamlets depend on visit order");
                    check(t.ground(x,y)!=0,"Hamlet leaves flooded ground");
                    if(t.commons.connection(x,y,0))road=true;
                    if(x>b.x()+4&&y>b.y()+4&&x<b.x()+b.w()-4&&y<b.y()+b.h()-4)check(Math.abs(h-t.construction.visualHeight(x,y))<.00001,"Unlevel hamlet foundation");
                }
                check(road,"Reserved hamlet lacks actual connecting road");
            }
            Landscape disabled=new Landscape("hamlet-fixture",new Rules(rules+"\nHamlets=false"));
            Landscape noRoad=new Landscape("hamlet-fixture",new Rules(rules+"\nTownConnections=false"));
            for(var b:selected){check(!disabled.commons.town(b.x(),b.y()),"Disabled hamlets still reserve land");check(!noRoad.commons.hamlet(b.x(),b.y()),"Hamlet without connecting roads");}
            var b=selected.get(0);
            String drawing="l,0,8,100,0,255,5,"+(b.x()+12)+","+(b.y()+12)+","+(b.x()+24)+","+(b.y()+12)+","+(b.x()+24)+","+(b.y()+28)+","+(b.x()+12)+","+(b.y()+28)+";";
            // Drawing validation rejects road overlap; choose a known off-road corner.
            if(!t.commons.connection(b.x()+16,b.y()+16,20)){
                Landscape drawn=new Landscape("hamlet-fixture",new Rules(rules+"\nCompactTownReservations=true\nDesign1="+drawing));
                check(!drawn.commons.hamlet(b.x(),b.y()),"Hamlet captures an authored building");
            }
        }
        Landscape legacy=new Landscape("hamlet-fixture",new Rules("Water=0\nHills=0"));
        check(legacy.commons.hamletSites(0,0).isEmpty(),"Old recipe inherits new hamlets");
        Landscape water=new Landscape("wet",new Rules("Hamlets=true\nHamletFrequency=1\nDesign1=g,0,36,100,0,255,50,32500,32500,34000,34000;"));
        for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++)for(var b:water.commons.hamletSites(x,y))
            for(int yy=b.y();yy<b.y()+b.h();yy+=8)for(int xx=b.x();xx<b.x()+b.w();xx+=8)check(water.unreservedGround(xx,yy)!=0,"Water survey skipped");
        System.out.println("PASS: "+checks+" hamlet assertions across "+sites+" sites: whole blocks, road retention, flat foundations, ownership, determinism, old/disabled recipes.");
    }
}
