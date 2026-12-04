package azasgenerator;

import java.util.*;

public final class NeighborhoodTest {
 private static int assertions;
 private static void check(boolean b,String why){assertions++;if(!b)throw new AssertionError(why);}
 public static void run(){
  int o=Commons.ORIGIN;
  String recipe="Towns=true\nTownLinkStyle=2\nTownLinkBend=1\nRoadEarthworks=true\nLotEarthworks=true\nCompactTownReservations=true\nTownShape=2\nLots=false\nRoads=false\nTownFrequency=1";
  boolean bent=false;
  for(String seed:List.of("12345","Aza café","different country"))for(int spacing:List.of(1024,1536)){
   Landscape land=new Landscape(seed,new Rules(recipe+"\nTownSpacing="+spacing/256+"\nTownSizeMax=3"));
   TownLinks roads=new TownLinks(land,spacing,768,6,1);
   for(int[] region:new int[][]{{0,0},{-1,-1},{1,1},{-32,0},{0,20}}){
    for(var s:roads.owner(region[0],region[1])){
     float length=(float)Math.hypot(s.bx()-s.ax(),s.by()-s.ay());
     for(int n=0;n<=Math.ceil(length*2);n++){
      float f=Math.min(1,n/Math.max(1,length*2));int x=(int)Math.floor(s.ax()+(s.bx()-s.ax())*f),y=(int)Math.floor(s.ay()+(s.by()-s.ay())*f);
      if(x<0||y<0||x>=64256||y>=64256)continue;
      check(land.road(x,y),"Connection has a surface gap");
      check(land.ground(x,y)!=0&&land.vegetation(x,y,land.ground(x,y))==0,"Connection is wet or wooded");
      if(Math.floorMod(x-o,spacing)>16&&Math.floorMod(y-o,spacing)>16)bent=true;
     }
    }
   }
   Landscape same=new Landscape(seed,new Rules(recipe+"\nTownSpacing="+spacing/256+"\nTownSizeMax=3"));
   Random r=new Random(21);
   for(int i=0;i<2000;i++){int x=o-200+r.nextInt(spacing+400),y=o-200+r.nextInt(spacing+400);check(land.commons.connection(x,y,2)==same.commons.connection(x,y,2),"Visit order changed a road");}
   for(int d=0;d<768;d++)check(land.commons.connection(o+d,o+3,0)&&land.commons.connection(o+3,o+d,0),"Town approach changed");
  }
  check(bent,"No surveyed road ever bends");
  String drawn="\nTownShape=1\nDesign1=l,0,6,60,1,255,50,32820,32820,32836,32820,32836,32836,32820,32836;";
  Landscape compact=new Landscape("12345",new Rules(recipe+drawn));
  check(!compact.commons.town(32825,32825),"Drawn building still owned by town");
  check(compact.commons.town(o+220,o+220),"Unrelated block in the same cell was excluded");
  check(compact.lots.plot(32825,32825,0)!=null,"Drawing was lost");
  Landscape legacy=new Landscape("12345",new Rules(recipe+drawn+"\nCompactTownReservations=false"));
  check(!legacy.commons.town(o+220,o+220),"Legacy reservation changed");
  BlockLayout layout=new BlockLayout("12345",new Rules(recipe));
  var b=layout.at(o,o);
  int edge=o+b.w();
  String cross="\nDesign1=l,0,6,60,1,255,50,"+(edge-8)+",32820,"+(edge+8)+",32820,"+(edge+8)+",32836,"+(edge-8)+",32836;";
  Landscape spanning=new Landscape("12345",new Rules(recipe+"\nTownShape=1"+cross));
  check(!spanning.commons.town(edge-1,32824)&&!spanning.commons.town(edge+1,32824),"Cross-block clearance missed one owner");
  for(int y=o;y<o+256;y+=8)for(int x=o;x<o+256;x+=8){var q=layout.at(x,y);check(compact.commons.town(x,y)==compact.commons.town(q.x(),q.y()),"Partial block reservation");}
  System.out.println("PASS: "+assertions+" neighborhood assertions: surveyed route continuity, clear roads, deterministic seams, town approaches, compact and legacy reservations.");
 }
}
