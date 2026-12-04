package azasgenerator;

import java.nio.charset.StandardCharsets;
import java.util.*;
import org.json.*;

/** Native tile palettes and authored-building geometry; no automatic template pool. */
public final class Catalog {
    public record Tile(int z,String sprite,String kind){}
    public record Building(String name,String category,String facing,int width,int height,Map<Long,List<Tile>> columns,int[][] rooms,List<String> roomNames){}
    public static final List<Building> BUILDINGS=List.of(); // Retired reconstruction pool; no template resources shipped.
    public static final JSONObject PALETTE=new JSONObject(resource("palette.json"));
    public static long key(int x,int y){return ((long)x<<32)^(y&0xffffffffL);}
    public static String resource(String name){try(var in=Catalog.class.getResourceAsStream("/azasgenerator/"+name)){if(in==null)throw new IllegalStateException("Missing verified resource "+name);return new String(in.readAllBytes(),StandardCharsets.UTF_8);}catch(java.io.IOException e){throw new IllegalStateException(e);}}
    public static String[] pool(String group){JSONArray a=PALETTE.getJSONObject("pools").getJSONArray(group);String[] out=new String[a.length()];for(int i=0;i<out.length;i++)out[i]=a.getString(i);return out;}
    public static int wallFaces(String sprite){return PALETTE.getJSONObject("wallFaces").optInt(sprite,0);}
    public static boolean groundAllowed(String sprite){JSONArray a=PALETTE.getJSONArray("groundTiles");for(int i=0;i<a.length();i++)if(sprite.equals(a.getString(i)))return true;return false;}
}
