package azasgenerator;

import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

public final class PreviewTest {
    private static final class Field extends Terrain {
        final AtomicInteger calls=new AtomicInteger();
        final CountDownLatch entered=new CountDownLatch(1),release=new CountDownLatch(1);
        final boolean block,broken;
        Field(boolean block,boolean broken){super("preview test",640,.25f,48,128,512,5,0,0,true);this.block=block;this.broken=broken;}
        public String row(int x,int y,int step,int width,int mode){
            int call=calls.incrementAndGet();
            if(block&&call==1){entered.countDown();try{if(!release.await(5,TimeUnit.SECONDS))throw new AssertionError("Test worker did not unblock");}catch(InterruptedException e){throw new AssertionError(e);}}
            if(broken)throw new IllegalArgumentException("Test failure");
            return width+":"+(x+y+mode)+";";
        }
    }
    private static PreviewJobs.Frame await(PreviewJobs jobs,long id)throws Exception {
        long deadline=System.nanoTime()+TimeUnit.SECONDS.toNanos(5);
        while(jobs.result(id)==null&&jobs.error(id).isEmpty()&&System.nanoTime()<deadline)Thread.sleep(1);
        if(jobs.result(id)==null)throw new AssertionError("Missing result: "+jobs.error(id));return jobs.result(id);
    }
    private static void detailed(PreviewJobs jobs)throws Exception {
        Terrain pattern=new Terrain("area",640,.25f,48,128,512,5,0,0,true){
            public int previewColor(int x,int y,int footprint,int mode){return ((x&255)<<16)|((y&255)<<8)|((x+y)&255);}
        };
        // One output pixel per world tile, regardless of the requested display size.
        var exact=await(jobs,jobs.requestArea(pattern,100,200,96,768,0)).image();
        if(exact.size()!=96||exact.smooth())throw new AssertionError("Tile view resampled or enlarged");
        for(int y=0;y<96;y++)for(int x=0;x<96;x++)if(exact.pixels()[y*96+x]!=pattern.previewColor(100+x,200+y,1,0))throw new AssertionError("Tile coordinate drift");
        var overview=await(jobs,jobs.requestArea(pattern,100,200,96,24,0)).image();
        if(!overview.smooth()||overview.pixels()[0]!=((102<<16)|(202<<8)|48))throw new AssertionError("Area average is not four covered tile samples");
        long hit=jobs.requestArea(pattern,100,200,96,24,0);
        if(jobs.result(hit).image()!=overview)throw new AssertionError("Detailed view cache miss");
        if(await(jobs,jobs.requestArea(pattern,100,200,192,24,0)).image()==overview)throw new AssertionError("Span absent from cache key");
        if(await(jobs,jobs.requestArea(pattern,100,200,96,48,0)).image().size()!=48)throw new AssertionError("Resolution absent from cache key");
        if(await(jobs,jobs.requestArea(pattern,0,0,12288,9000,0)).image().size()!=1024)throw new AssertionError("Image budget not bounded");
        Field blocked=new Field(true,false);long obsolete=jobs.requestArea(blocked,1,1,384,192,0);
        if(!blocked.entered.await(5,TimeUnit.SECONDS))throw new AssertionError("Area worker did not start");
        long latest=jobs.requestArea(pattern,100,200,96,96,0);blocked.release.countDown();await(jobs,latest);
        if(jobs.result(obsolete)!=null||blocked.calls.get()>256)throw new AssertionError("Cancelled detailed job exceeded its sampling batch");
        // A two-tile painted path between old 32-tile samples must survive overview filtering.
        String base="Towns=false\nLots=false\nRoads=false\nHills=0\nLevelWater=false\nWater=0\nDesign1=r,1,2,100,0,255,50,32002,31900,32002,32100;";
        Landscape path=new Landscape("thin path",new Rules(base));int background=0x173820;
        if(path.previewRoadInk(background,32002,32000,8,4)==background)throw new AssertionError("Thin path lost between samples");
        if(path.previewRoadInk(background,32030,32000,8,4)!=background)throw new AssertionError("Road ink escaped its pixel footprint");
        if(path.previewRoadInk(background,32002,32000,1,4)!=background||path.previewRoadInk(background,32002,32000,8,1)!=background)throw new AssertionError("Road ink changed exact tiles or height field");
        Landscape wet=new Landscape("wet road",new Rules("Towns=false\nLots=false\nRoads=false\nLevelWater=false\nDesign1=g,0,36,100,0,255,50,32000,32000,32120,32000;r,1,2,100,0,255,50,32000,32000,32120,32000;"));
        if(wet.ground(32050,32000)!=0||wet.previewRoadInk(background,32050,32000,8,4)!=background)throw new AssertionError("Unbuilt water crossing drawn as a road");
        jobs.clear();
        System.out.println("PASS: detailed world-span sampling, tile parity, area averaging, bounded resolution/cache, cancellation and thin-road/water filtering.");
    }
    public static void run()throws Exception {
        PreviewJobs jobs=new PreviewJobs();Field first=new Field(true,false),latest=new Field(false,false);
        long old=jobs.request(first,100,200,1,16,0);
        if(!first.entered.await(5,TimeUnit.SECONDS))throw new AssertionError("Worker did not start");
        long id=0;for(int i=0;i<30;i++)id=jobs.request(latest,300+i,400,1,16,0);
        first.release.countDown();PreviewJobs.Frame frame=await(jobs,id);
        if(jobs.result(old)!=null||first.calls.get()!=1||latest.calls.get()!=16||frame.image().pixels()[0]!=729)throw new AssertionError("Obsolete work or request queue survived");
        long cached=jobs.request(latest,329,400,1,16,0);
        if(jobs.result(cached)==null||jobs.result(cached).image()!=frame.image()||latest.calls.get()!=16)throw new AssertionError("Completed view was rebuilt");
        for(int i=0;i<14;i++)await(jobs,jobs.request(latest,800+i,900,1,16,0));
        if(jobs.cachedImages()!=8)throw new AssertionError("Unbounded cache");
        Field replacement=new Field(false,false);await(jobs,jobs.request(replacement,329,400,1,16,0));
        if(replacement.calls.get()!=16||jobs.cachedImages()!=1)throw new AssertionError("Stale settings in cache");
        Field stopped=new Field(true,false);long cancelled=jobs.request(stopped,100,200,1,16,0);
        if(!stopped.entered.await(5,TimeUnit.SECONDS))throw new AssertionError();jobs.cancel(cancelled);stopped.release.countDown();
        await(jobs,jobs.request(latest,901,902,1,16,1));
        if(jobs.result(cancelled)!=null||stopped.calls.get()!=1)throw new AssertionError("Cancelled view published");
        Field bad=new Field(false,true);long badId=jobs.request(bad,1,1,1,16,0);
        long deadline=System.nanoTime()+TimeUnit.SECONDS.toNanos(5);while(jobs.error(badId).isEmpty()&&System.nanoTime()<deadline)Thread.sleep(1);
        if(!jobs.error(badId).contains("Test failure"))throw new AssertionError("Worker error lost");
        await(jobs,jobs.request(latest,99,99,1,16,0));jobs.clear();
        if(jobs.cachedImages()!=0||jobs.result(id)!=null)throw new AssertionError("Preview close leaked cache");
        System.out.println("PASS: preview latest-request scheduling, cache hits/limits, setting invalidation, cancellation, error recovery and cleanup.");
        detailed(jobs);
    }
}
