package azasgenerator;
import org.json.*;
import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import zombie.ZomboidFileSystem;

/** Editable map recipes. A world receives a snapshot, never a live file reference. */
public final class Projects {
    private static Path library(){return Path.of(ZomboidFileSystem.instance.getCacheDir(),"Lua","AzasInfiniteGenerator","Maps").toAbsolutePath().normalize();}
    private static String name(String title){
        if(title==null)throw new IllegalArgumentException("Name your map first");String n=title.strip();
        if(n.isEmpty()||n.length()>60||n.endsWith(".")||n.chars().anyMatch(c->Character.isISOControl(c)||"/\\:*?\"<>|".indexOf(c)>=0))throw new IllegalArgumentException("Use 1-60 characters, without slashes or a final period");return n;
    }
    private static Path path(String title){return library().resolve("Map - "+name(title)+".iwmap.json");}
    private static String view(String text){String[] s=text.split(",",-1);if(s.length!=6)throw new IllegalArgumentException("Invalid editor view");int[] v=new int[6];
        for(int i=0;i<6;i++)v[i]=Integer.parseInt(s[i]);if(v[0]<0||v[0]>64255||v[1]<0||v[1]>64255||v[2]<1||v[2]>128||Integer.bitCount(v[2])!=1||v[3]<0||v[3]>7||v[4]<1||v[4]>8||v[5]<0||v[5]>1)throw new IllegalArgumentException("Invalid editor view");return text;
    }
    private static JSONObject validate(String text){if(text==null||text.length()>90000)throw new IllegalArgumentException("Map file is too large");JSONObject j=new JSONObject(text);
        if(!j.optString("format").equals("AzasInfiniteGeneratorMap")||j.optInt("version")!=1)throw new IllegalArgumentException("Unsupported map file");name(j.getString("name"));view(j.getString("view"));UUID.fromString(j.getString("revision"));
        JSONObject preset=j.getJSONObject("preset");if(preset.optInt("version")!=2||!preset.optString("scope","").isEmpty())throw new IllegalArgumentException("A map needs whole-world settings");Presets.importData(preset.toString());return j;
    }
    private static String read(Path file)throws Exception{if(!Files.isRegularFile(file,LinkOption.NOFOLLOW_LINKS)||Files.size(file)>360000)throw new IllegalArgumentException("Map file is missing or too large");return Files.readString(file,StandardCharsets.UTF_8);}
    private static JSONObject load(String title)throws Exception{JSONObject j=validate(read(path(title)));if(!j.getString("name").equalsIgnoreCase(name(title)))throw new IllegalArgumentException("Map name does not match its file");return j;}
    public static String list()throws Exception{if(!Files.isDirectory(library()))return "";List<String> names=new ArrayList<>();
        try(DirectoryStream<Path> files=Files.newDirectoryStream(library(),"Map - *.iwmap.json")){for(Path f:files)try{JSONObject j=validate(read(f));if(f.getFileName().toString().equalsIgnoreCase(path(j.getString("name")).getFileName().toString()))names.add(j.getString("name"));}catch(Exception ignored){}}
        names.sort(String.CASE_INSENSITIVE_ORDER);return String.join("\n",names);
    }
    private static String wire(JSONObject j){return "@name="+j.getString("name")+"\n@revision="+j.getString("revision")+"\n@view="+j.getString("view")+"\n"+Presets.importData(j.getJSONObject("preset").toString());}
    public static String open(String title)throws Exception{return wire(load(title));}
    public static synchronized String save(String title,String preset,String editorView,String expected)throws Exception{
        String n=name(title);JSONObject p=new JSONObject(preset);JSONObject j=new JSONObject().put("format","AzasInfiniteGeneratorMap").put("version",1).put("name",n).put("revision",UUID.randomUUID().toString()).put("view",view(editorView)).put("preset",p);
        String text=j.toString(2);validate(text);Files.createDirectories(library());Path file=path(n);
        if(Files.exists(file,LinkOption.NOFOLLOW_LINKS)){
            if(expected.isEmpty())throw new IllegalArgumentException("That map exists. Open it to update it, or use a different name.");
            if(!load(n).getString("revision").equals(expected))throw new IllegalArgumentException("This map changed on disk. Save under a new name to preserve both versions.");
        }else if(!expected.isEmpty())throw new IllegalArgumentException("The original map was moved. Save under a new name.");
        Path temporary=Files.createTempFile(library(),".saving-",".tmp");
        try{Files.writeString(temporary,text,StandardCharsets.UTF_8);validate(read(temporary));
            if(Files.exists(file))Files.copy(file,file.resolveSibling(file.getFileName()+".previous"),StandardCopyOption.REPLACE_EXISTING);
            try{Files.move(temporary,file,StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);}catch(AtomicMoveNotSupportedException e){Files.move(temporary,file,StandardCopyOption.REPLACE_EXISTING);}
        }finally{Files.deleteIfExists(temporary);}return wire(j);
    }
    public static String folder(){return library().toString();}
}
