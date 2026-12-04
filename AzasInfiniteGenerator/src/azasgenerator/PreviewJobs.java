package azasgenerator;

import java.util.LinkedHashMap;
import java.util.Map;

/** One worker and one pending request. Old slider/paint requests never form a queue. */
public final class PreviewJobs {
    public record Image(int size,int[] pixels,float low,float high,boolean smooth) {}
    public record Frame(long id,Image image) {}
    private record Key(int x,int y,int step,int size,int mode,int span) {}
    private record Job(long id,Terrain terrain,Key key) {}
    private final Map<Key,Image> cache=new LinkedHashMap<>(8,.75f,true){
        private static final long serialVersionUID=1;
        protected boolean removeEldestEntry(Map.Entry<Key,Image> entry){return size()>8;}
    };
    private Terrain cachedTerrain;
    private Thread worker;
    private Job pending;
    private volatile long latest;
    private volatile Frame completed;
    private volatile String failure="";

    public synchronized long request(Terrain terrain,int x,int y,int step,int size,int mode){
        return submit(terrain,new Key(x,y,Math.max(1,Math.min(128,step)),Math.max(1,Math.min(192,size)),Math.max(0,Math.min(7,mode)),0));
    }
    public synchronized long requestArea(Terrain terrain,int x,int y,int span,int size,int mode){
        return submit(terrain,areaKey(x,y,span,size,mode));
    }
    private static Key areaKey(int x,int y,int span,int size,int mode){
        span=Math.max(1,Math.min(12288,span));size=Math.max(1,Math.min(Math.min(1024,span),size));
        return new Key(x,y,0,size,Math.max(0,Math.min(7,mode)),span);
    }
    /** Same renderer for background PNG exports, without starting another worker. */
    public static Image renderArea(Terrain terrain,int x,int y,int span,int size,int mode){
        return buildArea(terrain,areaKey(x,y,span,size,mode),()->false);
    }
    private long submit(Terrain terrain,Key key){
        if(terrain!=cachedTerrain){cache.clear();cachedTerrain=terrain;}
        long id=++latest;failure="";completed=null;pending=null;
        Image image=cache.get(key);
        if(image!=null){completed=new Frame(id,image);return id;}
        pending=new Job(id,terrain,key);
        if(worker==null){worker=new Thread(this::work,"AzasInfiniteGenerator preview");worker.setDaemon(true);worker.setPriority(Thread.NORM_PRIORITY-1);worker.start();}
        notifyAll();return id;
    }
    public Frame result(long id){Frame frame=completed;return id==latest&&frame!=null&&frame.id()==id?frame:null;}
    public String error(long id){return id==latest?failure:"";}
    public synchronized void cancel(long id){if(id==latest){++latest;pending=null;completed=null;failure="";}}
    public synchronized void clear(){++latest;pending=null;completed=null;failure="";cache.clear();cachedTerrain=null;}
    public synchronized int cachedImages(){return cache.size();}
    private void work(){
        while(true){
            Job job;
            synchronized(this){while(pending==null)try{wait();}catch(InterruptedException ignored){}job=pending;pending=null;}
            try{
                Image image=build(job);
                synchronized(this){if(image!=null&&latest==job.id()){cache.put(job.key(),image);completed=new Frame(job.id(),image);}}
            }catch(Exception e){synchronized(this){if(latest==job.id())failure="Preview failed: "+e.getClass().getSimpleName()+": "+e.getMessage();}}
        }
    }
    private Image build(Job job){
        if(job.key().span()>0)return buildArea(job.terrain(),job.key(),()->latest!=job.id());
        Key k=job.key();int[] pixels=new int[k.size()*k.size()];float low=Float.POSITIVE_INFINITY,high=Float.NEGATIVE_INFINITY;
        for(int row=0;row<k.size();row++){
            if(latest!=job.id())return null;
            int y=k.y()+row*k.step(),column=0;
            String encoded=job.terrain().row(k.x(),y,k.step(),k.size(),k.mode());
            for(String run:encoded.split(";")){
                int colon=run.indexOf(':');int n=Integer.parseInt(run.substring(0,colon)),color=Integer.parseInt(run.substring(colon+1));
                if(n<=0||column+n>k.size())throw new IllegalArgumentException("Invalid preview row");
                java.util.Arrays.fill(pixels,row*k.size()+column,row*k.size()+column+n,color);column+=n;
            }
            if(column!=k.size())throw new IllegalArgumentException("Incomplete preview row");
            // Relief is only displayed in the height view. Keep the old sample grid.
            if(k.mode()==1)for(int x=0;x<k.size();x+=4){float h=job.terrain().height(k.x()+x*k.step(),y);low=Math.min(low,h);high=Math.max(high,h);}
        }
        return new Image(k.size(),pixels,k.mode()==1?low:0,k.mode()==1?high:0,false);
    }
    private static Image buildArea(Terrain t,Key k,java.util.function.BooleanSupplier cancelled){
        int size=k.size();int[] pixels=new int[size*size];
        float footprint=(float)k.span()/size,low=Float.POSITIVE_INFINITY,high=Float.NEGATIVE_INFINITY;
        int samples=footprint>1?2:1,shade=Math.max(1,Math.round(footprint));
        for(int row=0;row<size;row++){
            if(cancelled.getAsBoolean())return null;
            for(int col=0;col<size;col++){
                if((col&63)==0&&cancelled.getAsBoolean())return null;
                int r=0,g=0,b=0;
                for(int sy=0;sy<samples;sy++)for(int sx=0;sx<samples;sx++){
                    int x=(int)Math.floor(k.x()+(col+(sx+.5f)/samples)*footprint);
                    int y=(int)Math.floor(k.y()+(row+(sy+.5f)/samples)*footprint);
                    int c=t.previewColor(x,y,shade,k.mode());r+=(c>>16)&255;g+=(c>>8)&255;b+=c&255;
                }
                int n=samples*samples,c=((r/n)<<16)|((g/n)<<8)|(b/n);
                float x=k.x()+(col+.5f)*footprint,y=k.y()+(row+.5f)*footprint;
                pixels[row*size+col]=t.previewRoadInk(c,x,y,footprint,k.mode());
                if(k.mode()==1&&(col&3)==0){float h=t.height(x,y);low=Math.min(low,h);high=Math.max(high,h);}
            }
        }
        return new Image(size,pixels,k.mode()==1?low:0,k.mode()==1?high:0,footprint>1);
    }
}
