package azasgenerator;

import java.lang.reflect.Field;
import java.util.Map;
import java.util.WeakHashMap;
import me.zed_0xff.zombie_buddy.Exposer;
import zombie.iso.IsoWorld;
import zombie.iso.worldgen.WorldGenChunk;
import zombie.iso.worldgen.biomes.Biome;
import zombie.iso.worldgen.biomes.IBiome;
import zombie.network.GameClient;
import zombie.network.GameServer;

@Exposer.LuaClass(name="AzasInfiniteGenerator")
public final class World {
    public static final String MAP="Aza Infinite World";
    public static volatile Terrain terrain=new Terrain("Azakaela's wilderness",640,.32f,8,384,1024,4,0,0,true);
    private static final Map<WorldGenChunk,Map<String,Biome>> cache=new WeakHashMap<>();
    private static final Field biomes;
    static {try{biomes=WorldGenChunk.class.getDeclaredField("biomes");biomes.setAccessible(true);}catch(Exception e){throw new ExceptionInInitializerError(e);}}
    public static boolean active(){return !GameClient.client && !GameServer.server && IsoWorld.instance!=null && MAP.equals(IsoWorld.instance.getMap());}
    public static void configure(String seed,double scale,double water,double height,double hillScale,double spacing,double width,double temp,double wet,boolean roads){terrain=new Terrain(seed,(float)scale,(float)water,(float)height,(float)hillScale,(float)spacing,(float)width,(float)temp,(float)wet,roads);}
    public static String configureV2(String seed,String options){try{Rules rules=new Rules(options);if(terrain instanceof Landscape current&&current.seed.equals(seed)&&current.rules.encoded().equals(rules.encoded()))return "";Terrain next=new Landscape(seed,rules);terrain=next;return "";}catch(IllegalArgumentException e){return e.getMessage();}}
    public static String validateDesign(String drawing){try{Design d=new Design(drawing,0,terrain.water);if(terrain instanceof Landscape t)for(var m:d.marks)if(m.kind()=='l')Town.build(m,t);return "";}catch(Exception e){return e.getMessage()==null?"Invalid drawing":e.getMessage();}}
    public static boolean townAt(double x,double y){return terrain instanceof Landscape t&&t.commons.town((int)Math.floor(x),(int)Math.floor(y));}
    public static boolean hamletAt(double x,double y){return terrain instanceof Landscape t&&t.commons.hamlet((int)Math.floor(x),(int)Math.floor(y));}
    public static boolean connectorAt(double x,double y,double margin){return terrain instanceof Landscape t&&t.commons.connection((int)Math.floor(x),(int)Math.floor(y),(int)margin);}
    public static int version(){return Terrain.VERSION;}
    public static String previewRow(double x,double y,double step,double width,double mode){return terrain.row((int)x,(int)y,(int)Math.max(1,step),Math.min(192,Math.max(1,(int)width)),(int)mode);}
    public static double requestPreview(double x,double y,double step,double size,double mode){return PreviewImages.request(terrain,(int)x,(int)y,(int)step,(int)size,(int)mode);}
    public static double requestDetailedPreview(double x,double y,double span,double size,double mode){return PreviewImages.requestArea(terrain,(int)x,(int)y,(int)span,(int)size,(int)mode);}
    public static String previewState(double id){return PreviewImages.state((long)id);}
    public static zombie.core.textures.Texture previewTexture(double id){return PreviewImages.texture((long)id);}
    public static double previewLow(double id){return PreviewImages.low((long)id);}
    public static double previewHigh(double id){return PreviewImages.high((long)id);}
    public static void cancelPreview(double id){PreviewImages.cancel((long)id);}
    public static void closePreview(){PreviewImages.close();}
    public static String biomeName(double x,double y){return Terrain.NAMES[terrain.biome((float)x,(float)y)];}
    public static double heightAt(double x,double y){return terrain.height((float)x,(float)y);}
    public static String forestWeights(){return terrain instanceof Landscape t?t.forestProfile.encoded():new ForestProfile(new Rules("")).encoded();}
    public static String exportPreset(String seed,String settings){return Presets.export(seed,settings);}
    public static String exportSection(String seed,String settings,String group){try{return Presets.exportSection(seed,settings,group);}catch(Exception e){return "ERROR:"+e.getMessage();}}
    public static String savePreset(String name,String text){try{return Presets.saveNamed(name,text);}catch(Exception e){return "ERROR:"+e.getMessage();}}
    public static String loadPreset(String name){try{return Presets.loadNamed(name);}catch(Exception e){return "ERROR:"+e.getMessage();}}
    public static String listPresets(){try{return Presets.listSaved();}catch(Exception e){return "ERROR:"+e.getMessage();}}
    public static String importPreset(String text){try{return Presets.importData(text);}catch(Exception e){return "ERROR:"+e.getMessage();}}
    public static String exportPreview(double x,double y,double step){return Presets.exportImages((int)x,(int)y,(int)step);}
    public static String listMaps(){try{return Projects.list();}catch(Exception e){return "ERROR:"+e.getMessage();}}
    public static String openMap(String name){try{return Projects.open(name);}catch(Exception e){return "ERROR:"+e.getMessage();}}
    public static String saveMap(String name,String preset,String view,String revision){try{return Projects.save(name,preset,view,revision);}catch(Exception e){return "ERROR:"+e.getMessage();}}
    public static String mapFolder(){return Projects.folder();}
    public static String exportStatus(){return Presets.exportStatus();}
    public static void finishBuildings(zombie.characters.IsoPlayer player){BuildingFinish.step(player);}
    public static int zoneIndex(int x,int y){return terrain.zone(x,y);}
    @SuppressWarnings("unchecked")
    public static IBiome select(WorldGenChunk owner,int x,int y){try{Map<String,Biome> palette; synchronized(cache){palette=cache.get(owner);if(palette==null){palette=(Map<String,Biome>)biomes.get(owner);for(String key:Terrain.KEYS)if(!palette.containsKey(key))throw new IllegalStateException("Missing native biome "+key);cache.put(owner,palette);}}
        String key=terrain.biomeKey(x,y);IBiome result=palette.get(key);if(result==null)throw new IllegalStateException("Missing native landscape biome "+key);return result;
    }catch(ReflectiveOperationException e){throw new IllegalStateException("Aza Infinite World cannot select its biomes",e);}}
    public static void main(String[] args){System.out.println("[Aza Infinite World] 0.15.0 - wilderness with optional experimental towns / terrain revision 2");}
}
