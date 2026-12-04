package azasgenerator;
import java.util.*;

public final class CommonsTest {
 private static void check(boolean value,String message){if(!value)throw new AssertionError(message);}
 public static void run(){
  String rules="Towns=true\nLots=false\nTownFrequency=1\nTownSizeMin=1\nTownSizeMax=1\nTownSpacing=6\nWater=.4\nDarkThreshold=.5";
  Landscape a=new Landscape("12345",new Rules(rules));
  int o=Commons.ORIGIN,spacing=1536;
  check(a.commons.town(o,o)&&a.commons.town(o+255,o+255),"Starting town bounds");
  check(!a.commons.town(o-1,o)&&!a.commons.town(o+256,o+12),"Town leaks across cell");
  int tested=0;
  for(int ry=-10;ry<=10;ry++)for(int rx=-10;rx<=10;rx++){
   int x=o+rx*spacing,y=o+ry*spacing;
   check(a.commons.town(x,y),"Town missing");
   for(int d=0;d<spacing;d++){
    check(a.road(x+d,y+3)&&a.ground(x+d,y+3)!=0,"Horizontal connection gap");
    check(a.road(x+3,y+d)&&a.ground(x+3,y+d)!=0,"Vertical connection gap");
    check(a.vegetation(x+d,y+3,a.ground(x+d,y+3))==0,"Tree on connecting road");
    tested+=2;
   }
   for(int yy=0;yy<256;yy+=31)for(int xx=0;xx<256;xx+=31){
    check(a.biomeKey(x+xx,y+yy).equals("aig_road"),"Native foliage invades town");
    check(a.details.at(x+xx,y+yy).isEmpty()&&a.lots.tiles(x+xx,y+yy).isEmpty(),"Native decoration invades town");
   }
  }
  Landscape off=new Landscape("12345",new Rules("Towns=false"));
  check(!off.commons.town(o,o)&&!off.commons.connection(o,o,0),"Towns off still reserves land");
  Landscape fresh=new Landscape("12345",new Rules("Hamlets=true\nTownConnections=true"));
  check(!fresh.commons.town(o,o)&&!fresh.commons.connection(o,o,0)&&!fresh.commons.hamlet(o,o),"Default wilderness reserved settlement land");
  Landscape rare=new Landscape("12345",new Rules("Towns=true\nTownFrequency=0"));
  check(rare.commons.town(o,o)&&!rare.commons.town(o+spacing,o),"Frequency zero must keep only starting town");
  Landscape noLinks=new Landscape("12345",new Rules("Towns=true\nTownConnections=false"));
  check(!noLinks.commons.connection(o+400,o+3,0),"Connections off");
  String drawing="Design1=l,0,6,60,1,255,50,32820,32820,32836,32820,32836,32836,32820,32836;";
  Landscape manual=new Landscape("12345",new Rules(rules+"\n"+drawing));
  check(!manual.commons.town(o+100,o+100)&&manual.lots.authored.size()==1,"Authored building must reserve entire cell");
  check(manual.lots.plot(32825,32825,0)!=null,"Authored building lost");
  try{new Landscape("12345",new Rules(rules+"\n"+drawing.replace("32820,32820,32836,32820,32836,32836,32820,32836","32768,32820,32784,32820,32784,32836,32768,32836")));throw new AssertionError("Building on road accepted");}catch(IllegalArgumentException expected){}
  Landscape ruins=new Landscape("12345",new Rules(rules+"\nLots=true\nSettlements=1\nSettlementSpacing=256"));
  for(int dy=0;dy<4;dy++)for(int dx=0;dx<4;dx++)check(ruins.lots.regionAt(o+dx*256+128,o+dy*256+128).plots().isEmpty(),"Old settings revived automatic ruins");
  String wire=Presets.export("shared",rules+"\nTown_FloorsMin=4\nTown_FloorsMax=12\n"+drawing);
  String restored=Presets.importData(wire);
  check(restored.contains("Town_SettlementStyle=1")&&restored.contains("Town_WidthMin=12")&&restored.contains("Town_DepthMin=18"),"Legacy preset adopted compact house dimensions");
  check(restored.contains("Town_FloorsMax=12")&&restored.contains(drawing),"Shared settings lost");
  for(String group:List.of("Towns","Town lots","Town buildings","Town materials","Town life","Town wear"))check(!Presets.importData(Presets.exportSection("shared",rules,group)).isBlank(),"Partial town profile failed");
  Landscape same=new Landscape("12345",new Rules(rules));
  Random random=new Random(9);
  for(int i=0;i<10000;i++){int x=random.nextInt(64256),y=random.nextInt(64256);check(a.commons.town(x,y)==same.commons.town(x,y)&&a.commons.connection(x,y,0)==same.commons.connection(x,y,0),"Visit order affects ownership");}
  check(!a.commons.town(-1,o)&&!a.commons.town(64256,o),"Bounds violation");
  System.out.println("PASS: town ownership, "+tested+" connecting road samples, dry/clear routes, authored-cell reservation, ruin separation, shared/partial presets, seeds and bounds.");
 }
}
