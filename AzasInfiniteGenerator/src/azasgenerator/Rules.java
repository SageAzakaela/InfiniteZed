package azasgenerator;

import java.util.HashMap;
import java.util.Map;

/** Small data-only wire format. Never evaluates pasted settings as code. */
public final class Rules {
    private final Map<String,String> values=new HashMap<>();
    public Rules(String encoded){
        if(encoded==null)return;
        if(encoded.length()>65536)throw new IllegalArgumentException("Landscape settings are too long");
        for(String line:encoded.split("\\n")){int at=line.indexOf('=');if(at>0)values.put(line.substring(0,at),line.substring(at+1));}
    }
    public String text(String key,String fallback){return values.getOrDefault(key,fallback);}
    public String encoded(){StringBuilder result=new StringBuilder();new java.util.TreeMap<>(values).forEach((key,value)->result.append(key).append('=').append(value).append('\n'));return result.toString();}
    public float num(String key,float fallback,float min,float max){try{float n=Float.parseFloat(text(key,""));return Float.isFinite(n)?Math.max(min,Math.min(max,n)):fallback;}catch(NumberFormatException e){return fallback;}}
    public int integer(String key,int fallback,int min,int max){return (int)num(key,fallback,min,max);}
    public boolean on(String key,boolean fallback){return Boolean.parseBoolean(text(key,Boolean.toString(fallback)));}
}
