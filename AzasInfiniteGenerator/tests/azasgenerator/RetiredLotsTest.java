package azasgenerator;
import java.util.*;
import org.json.*;

/** Removal must also hold for frozen old recipes, not just new defaults. */
public final class RetiredLotsTest {
 static void check(boolean v,String why){if(!v)throw new AssertionError(why);}
 public static void run(){
  String[] retired={"Lots","Settlements","SettlementSpacing","SettlementLots","LotPadding","RuinDecay","RuinCollapse","RuinOvergrowth","RuinDebris","ResidentialWeight","CommercialWeight","IndustrialWeight"};
  String old="Towns=false\nRoads=false\nLots=true\nSettlements=1\nSettlementSpacing=256\nSettlementLots=24\nRuinDecay=1";
  check(Catalog.BUILDINGS.isEmpty(),"Templates still loaded");
  int samples=0;
  for(String seed:List.of("12345","wet forest","old saved town"))for(boolean fill:new boolean[]{false,true}){
   Landscape a=new Landscape(seed,new Rules(old+"\nLotEarthworks="+fill)),b=new Landscape(seed,new Rules(old+"\nLots=false\nLotEarthworks="+fill));
   Random r=new Random(762);
   for(int i=0;i<2000;i++){
    int x=r.nextInt(64256),y=r.nextInt(64256);
    check(a.lots.regionAt(x,y).plots().isEmpty()&&a.lots.plot(x,y,24)==null&&a.lots.tiles(x,y).isEmpty(),"Retired site generated");
    check(!a.lots.road(x,y)&&Float.isInfinite(a.lots.roadDistance(x,y)),"Retired site left access road");
    check(a.ground(x,y)==b.ground(x,y)&&a.height(x,y)==b.height(x,y)&&a.vegetation(x,y,a.ground(x,y))==b.vegetation(x,y,b.ground(x,y)),"Old Lots flag still changes landscape");samples++;
   }
  }
  JSONObject data=new JSONObject(Presets.export("old",old));
  for(String k:retired)data.getJSONObject("settings").put(k,k.equals("Lots")?"true":"1");
  String imported=Presets.importData(data.toString());JSONObject exported=new JSONObject(Presets.export("old",imported));
  for(String k:retired)check(!exported.getJSONObject("settings").has(k),"Retired key survives export");
  JSONObject section=new JSONObject(Presets.exportSection("old","LotEarthworks=true\nLotApron=6","Lots"));
  for(String k:retired)section.getJSONObject("settings").put(k,"1");
  String restored=Presets.importData(section.toString());check(restored.contains("LotApron=6")&&restored.contains("LotEarthworks=true"),"Site controls lost importing old section");
  JSONObject wrong=new JSONObject(Presets.exportSection("old","","Roads"));wrong.getJSONObject("settings").put("Lots",true);
  try{Presets.importData(wrong.toString());throw new AssertionError("Retired key accepted outside original scope");}catch(IllegalArgumentException expected){}
  data.getJSONObject("settings").put("UnknownRuinKnob",1);
  try{Presets.importData(data.toString());throw new AssertionError("Unknown setting accepted");}catch(IllegalArgumentException expected){}
  Landscape drawn=new Landscape("old",new Rules(old+"\nLotEarthworks=true\nDesign1=l,0,8,100,0,255,5,32180,32000,32204,32000,32204,32024,32180,32024;"));
  check(drawn.lots.authored.size()==1&&!drawn.lots.tiles(32190,32010).isEmpty(),"Retirement removed authored building");
  System.out.println("PASS: retired ruins absent at "+samples+" samples; old whole/section presets migrate, unknown fields reject, authored building remains.");
 }
}
