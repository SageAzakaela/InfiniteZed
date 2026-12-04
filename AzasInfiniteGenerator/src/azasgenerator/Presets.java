package azasgenerator;
import org.json.*;
import java.util.*;
import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.awt.image.BufferedImage;
import javax.imageio.ImageIO;
import zombie.ZomboidFileSystem;

/** Data-only sharing; no Lua evaluation, arbitrary paths, or network access. */
public final class Presets {
    private static final JSONArray SCHEMA=new JSONArray(Catalog.resource("options.json"));
    private static final Set<String> GROUPS=Set.of("Terrain","Vegetation","Roads","Lots","Details","Palette","Hills","Survival","Design","Towns","Town lots","Town buildings","Town materials","Town life","Town wear");
    public static String export(String seed,String encoded){Rules r=new Rules(encoded);JSONObject values=new JSONObject();for(int i=0;i<SCHEMA.length();i++){JSONArray row=SCHEMA.getJSONArray(i);String key=row.getString(0);values.put(key,key.equals("Seed")?seed:r.text(key,legacyDefault(row)));}return new JSONObject().put("format","AzasInfiniteGenerator").put("version",2).put("settings",values).toString(2);}
    private static String legacyDefault(JSONArray row){return switch(row.getString(0)){case "HillModel","TreeLayout","Town_SpaceUse","Town_UtilityLines","Town_FamilyLayouts","Town_SettlementStyle"->"1";case "LocalTerrain","Hamlets"->"false";case "Town_LotsMin"->"4";case "Town_LotsMax"->"8";case "Town_Cottages"->"8";case "Town_PairedHomes"->"20";case "Town_WidthMin"->"12";case "Town_WidthMax"->"18";case "Town_DepthMin"->"18";case "Town_DepthMax"->"24";case "Town_FloorsMin"->"2";case "Town_FloorsMax"->"4";case "Town_CommercialMin"->"1";case "Town_Balconies"->"33";case "Town_Penthouses"->"25";case "Town_RoofLounges"->"100";case "Town_RoofGardens"->"33";case "Town_RoofAwnings"->"50";case "Town_Garages"->"67";case "Town_Sheds"->"85";case "Town_CommunalSpace"->"65";case "Town_CourtyardGroups"->"30";case "Town_Additions"->"45";default->row.get(2).toString();};}
    private static final Set<String> RETIRED=Set.of("Lots","Settlements","SettlementSpacing","SettlementLots","LotPadding","RuinDecay","RuinCollapse","RuinOvergrowth","RuinDebris","ResidentialWeight","CommercialWeight","IndustrialWeight");
    private static boolean inGroup(JSONArray row,String group){return group.isEmpty()||row.getString(7).equals(group)&&!Set.of("Seed","Revision").contains(row.getString(0));}
    public static String exportSection(String seed,String encoded,String group){
        if(group==null||group.isEmpty())return export(seed,encoded);
        if(!GROUPS.contains(group))throw new IllegalArgumentException("Unknown section");
        JSONObject root=new JSONObject(export(seed,encoded)),values=root.getJSONObject("settings");
        for(int i=0;i<SCHEMA.length();i++){JSONArray row=SCHEMA.getJSONArray(i);if(!inGroup(row,group))values.remove(row.getString(0));}
        // Older releases must reject a partial preset, not reset the other tabs.
        return root.put("version",3).put("scope",group).toString(2);
    }
    public static String importData(String text){
        if(text==null||text.length()>80000)throw new IllegalArgumentException("Preset is too large");JSONObject root=new JSONObject(text);JSONObject values;
        if(root.optString("format").equals("AzasInfiniteGenerator")){if(root.optInt("version")!=2&&root.optInt("version")!=3)throw new IllegalArgumentException("Unsupported preset version");values=root.getJSONObject("settings");}
        else throw new IllegalArgumentException("Use an Aza Infinite World preset. Offline Infinit files use a different schema; their masks and export paths cannot be imported as live-world rules.");
        String group=root.optString("scope","");if(!group.isEmpty()&&!GROUPS.contains(group))throw new IllegalArgumentException("Unknown preset section");
        if((root.getInt("version")==3)!=!group.isEmpty())throw new IllegalArgumentException("Section presets require version 3 and a named section");
        Set<String> known=new HashSet<>();StringBuilder encoded=new StringBuilder(),validation=new StringBuilder();String seed="12345";
        for(int i=0;i<SCHEMA.length();i++){JSONArray row=SCHEMA.getJSONArray(i);String key=row.getString(0),kind=row.getString(1);known.add(key);String value=values.has(key)?values.get(key).toString():key.equals("Towns")?"true":legacyDefault(row);
            boolean included=inGroup(row,group);if(!included&&values.has(key))throw new IllegalArgumentException("Setting outside "+group+": "+key);
            if(value.indexOf('\n')>=0||value.indexOf('\r')>=0||value.length()>4096)throw new IllegalArgumentException("Invalid preset value: "+key);
            if(kind.equals("boolean")){if(!value.equals("true")&&!value.equals("false"))throw new IllegalArgumentException("Expected a checkbox value for "+key);}
            else if(!kind.equals("string")){double n;try{n=Double.parseDouble(value);}catch(NumberFormatException e){throw new IllegalArgumentException("Invalid number for "+key);}if(!Double.isFinite(n)||n<row.getDouble(3)||n>row.getDouble(4)||!kind.equals("double")&&n!=Math.floor(n))throw new IllegalArgumentException("Value outside range for "+key);}
            if(key.equals("Seed"))seed=value;validation.append(key).append('=').append(value).append('\n');if(included)encoded.append(key).append('=').append(value).append('\n');
        }
        for(String key:values.keySet())if(!known.contains(key)){
            if(RETIRED.contains(key)&&(group.isEmpty()||group.equals("Lots")))continue;
            throw new IllegalArgumentException("Unknown setting: "+key);
        }
        new Landscape(seed,new Rules(validation.toString()));return encoded.toString();
    }
    private static Path library(){return Path.of(ZomboidFileSystem.instance.getCacheDir(),"Lua","AzasInfiniteGenerator","Presets").toAbsolutePath().normalize();}
    private static String label(String name){
        if(name==null)throw new IllegalArgumentException("Give your preset a name");String s=name.strip();
        if(s.isEmpty()||s.length()>60||s.chars().anyMatch(c->Character.isISOControl(c)||"/\\:*?\"<>|".indexOf(c)>=0))throw new IllegalArgumentException("Use a name of 1-60 characters without slashes or control characters");
        return s;
    }
    private static Path presetPath(String name)throws Exception{
        byte[] digest=MessageDigest.getInstance("SHA-256").digest(label(name).toLowerCase(Locale.ROOT).getBytes(StandardCharsets.UTF_8));
        return library().resolve("preset-"+HexFormat.of().formatHex(digest)+".json");
    }
    public static synchronized String saveNamed(String name,String text)throws Exception{
        String title=label(name);importData(text);String saved=new JSONObject(text).put("name",title).toString(2);
        if(saved.length()>80000)throw new IllegalArgumentException("Preset is too large");
        Path path=presetPath(title);Files.createDirectories(library());
        try{Files.writeString(path,saved,StandardCharsets.UTF_8,StandardOpenOption.CREATE_NEW,StandardOpenOption.WRITE);}
        catch(FileAlreadyExistsException e){throw new IllegalArgumentException("That name already exists. Choose another name to keep both versions.");}
        return "Saved locally: "+title;
    }
    public static String loadNamed(String name)throws Exception{
        Path path=presetPath(name);if(Files.size(path)>160000)throw new IllegalArgumentException("Preset is too large");
        String text=Files.readString(path,StandardCharsets.UTF_8);importData(text);return text;
    }
    public static String listSaved()throws Exception{
        Path base=library();if(!Files.isDirectory(base))return "";
        List<String> names=new ArrayList<>();
        try(DirectoryStream<Path> entries=Files.newDirectoryStream(base,"preset-*.json")){
            for(Path path:entries){try{
                if(!Files.isRegularFile(path,LinkOption.NOFOLLOW_LINKS)||Files.size(path)>160000)continue;
                String text=Files.readString(path,StandardCharsets.UTF_8);importData(text);
                String title=label(new JSONObject(text).getString("name"));if(path.equals(presetPath(title)))names.add(title);
            }catch(Exception ignored){/* A damaged preset must not hide the others. */}}
        }
        names.sort(String.CASE_INSENSITIVE_ORDER);return String.join("\n",names);
    }
    private static volatile String exportStatus="";
    private static boolean exporting;
    public static String exportStatus(){return exportStatus;}
    public static synchronized String exportImages(int x,int y,int step){
        if(exporting)return exportStatus;
        Terrain snapshot=World.terrain;int stride=Math.max(1,Math.min(128,step));
        Path base=Path.of(ZomboidFileSystem.instance.getCacheDir(),"Lua","AzasInfiniteGenerator","Exports").toAbsolutePath().normalize();
        exporting=true;exportStatus="Exporting this preview...";
        Thread worker=new Thread(()->{try{writeImages(snapshot,base,x,y,stride);}finally{synchronized(Presets.class){exporting=false;}}},"AIG preview export");worker.setDaemon(true);worker.start();return exportStatus;
    }
    private static void writeImages(Terrain snapshot,Path base,int x,int y,int step){try{
        Files.createDirectories(base);
        String id="preview-"+java.time.LocalDateTime.now().format(java.time.format.DateTimeFormatter.ofPattern("yyyyMMdd-HHmmss-SSS"));Path dir=base.resolve(id);Files.createDirectory(dir);
        String[] names={"landscape","height","ground","vegetation","roads","lots","details","objects"};
        int span=96*step,size=Math.min(768,span);
        for(int mode=0;mode<names.length;mode++){
            exportStatus="Exporting map image "+(mode+1)+" of "+names.length+"...";
            var pixels=PreviewJobs.renderArea(snapshot,x,y,span,size,mode);
            BufferedImage image=new BufferedImage(size,size,BufferedImage.TYPE_INT_RGB);
            image.setRGB(0,0,size,size,pixels.pixels(),0,size);
            ImageIO.write(image,"png",dir.resolve(names[mode]+".png").toFile());
        }
        Files.writeString(dir.resolve("window.json"),new JSONObject().put("x",x).put("y",y).put("step",(double)span/size).put("pixels",size).put("viewStep",step).put("span",span).put("sampling","area-filtered; thin roads emphasized when zoomed out").put("seed",snapshot.seed).toString(2));
        if(snapshot instanceof Landscape landscape)Files.writeString(dir.resolve("preset.json"),export(snapshot.seed,landscape.rules.encoded()));
        exportStatus="Saved: "+dir;
    }catch(Exception e){exportStatus="Export failed: "+e.getMessage();}}
}
