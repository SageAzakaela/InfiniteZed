package azasgenerator;

import java.util.*;

/** Shared region junctions keep routes identical across streamed boundaries.
 * Segment buckets and a bounded cache avoid testing a whole network per tile.
 */
final class Roads {
    private final Landscape t;
    private final float spacing,width,sideWidth,branchLength,curve;
    private final int branches,angles,style;
    private final Rules rules;
    private final boolean followHills;
    private final float maxSlope,slopePenalty;
    private final Map<Long,Float> surveyCache=new LinkedHashMap<>(128,.75f,true){private static final long serialVersionUID=1;protected boolean removeEldestEntry(Map.Entry<Long,Float> e){return size()>8192;}};
    private final ContourPaths.Field survey=new ContourPaths.Field(){
        public float height(float x,float y){return followHills?t.surveyHeight(x,y):0;}
        public float cost(float x,float y){
            int ix=(int)Math.floor(x),iy=(int)Math.floor(y);long key=key(ix,iy);Float old=surveyCache.get(key);if(old!=null)return old;
            int ground=t.surveyGround(ix,iy);float cost=1;
            if(ground==0)cost=earthworks?2:Float.POSITIVE_INFINITY;
            else if(rules.on("RoadAvoidTrees",true)){int v=t.surveyVegetation(ix,iy,ground);if(v>=3&&v<=5)cost+=v*.2f;}
            if(cost>rules.num("RoadMaxCost",3,.5f,10))cost=Float.POSITIVE_INFINITY;
            surveyCache.put(key,cost);return cost;
        }
    };
    private final Tier[] tiers=new Tier[4];
    private final boolean earthworks;
    private record Tier(int count,int width,int min,int max,int snap,int angles){}
    private final Map<Long,Map<Long,List<Segment>>> cache=new LinkedHashMap<>(32,.75f,true){private static final long serialVersionUID=1;protected boolean removeEldestEntry(Map.Entry<Long,Map<Long,List<Segment>>> e){return size()>24;}};
    private final Map<Long,List<Segment>> owners=new LinkedHashMap<>(64,.75f,true){private static final long serialVersionUID=1;protected boolean removeEldestEntry(Map.Entry<Long,List<Segment>> e){return size()>64;}};
    Roads(Landscape t,Rules r){this.t=t;rules=r;spacing=t.roadSpacing;width=t.roadWidth;sideWidth=r.num("SideRoadWidth",2,1,8);branches=r.integer("SideBranches",3,0,8);branchLength=r.num("BranchLength",90,20,256);curve=r.num("RoadBend",.4f,0,1);angles=r.integer("RoadAngles",2,1,3);style=r.integer("RoadStyle",1,1,2);
        earthworks=r.on("RoadEarthworks",false);followHills=r.on("RoadFollowHills",true)&&t.amplitude>0&&(!earthworks||t.localTerrain);maxSlope=r.num("RoadMaxSlope",25,5,100)/100f;slopePenalty=r.num("RoadSlopePenalty",6,0,12);
        String[] names={"Highway","Major","Main","Side"};int[] widths={8,5,4,2},min={140,100,75,45},max={260,190,150,95},snap={9,6,6,3};
        for(int i=0;i<4;i++){String n=names[i];int lo=r.integer(n+"MinLength",min[i],12,512),hi=r.integer(n+"MaxLength",max[i],12,768),a=r.integer(n+"Angles",1,1,4);if(lo>hi)throw new IllegalArgumentException(n+" minimum road length exceeds maximum");tiers[i]=new Tier(r.integer(n+"Count",2,0,6),r.integer(n+"Width",widths[i],1,14),lo,hi,r.integer(n+"Snap",snap[i],1,24),a==1?angles:a-1);}
    }
    private static long key(int x,int y){return ((long)x<<32)^(y&0xffffffffL);}
    private float random(int x,int y,int salt){return t.lattice(x,y,salt+rules.integer("RoadSeed",0,-1000000,1000000));}
    private float[] hub(int x,int y){return new float[]{(x+.25f+.5f*random(x,y,102))*spacing,(y+.25f+.5f*random(x,y,104))*spacing};}
    synchronized boolean contains(int x,int y){
        if(style==2)return t.roadDistance(x,y)<width/2;
        int rx=(int)Math.floor(x/spacing),ry=(int)Math.floor(y/spacing);long k=key(rx,ry);
        Map<Long,List<Segment>> buckets=cache.get(k);if(buckets==null){buckets=build(rx,ry);cache.put(k,buckets);}
        List<Segment> list=buckets.get(key(Math.floorDiv(x,32),Math.floorDiv(y,32)));if(list==null)return false;
        for(Segment s:list)if(s.near(x,y))return true;return false;
    }
    synchronized float distance(float x,float y){
        if(style==2)return Math.max(0,t.roadDistance(x,y)-width/2);
        int rx=(int)Math.floor(x/spacing),ry=(int)Math.floor(y/spacing);long k=key(rx,ry);
        Map<Long,List<Segment>> buckets=cache.get(k);if(buckets==null){buckets=build(rx,ry);cache.put(k,buckets);}
        List<Segment> list=buckets.get(key(Math.floorDiv((int)Math.floor(x),32),Math.floorDiv((int)Math.floor(y),32)));float result=Float.POSITIVE_INFINITY;
        if(list!=null)for(Segment s:list)result=Math.min(result,Math.max(0,Design.lineDistance(x,y,s.ax,s.ay,s.bx,s.by)-s.radius));return result;
    }
    synchronized void visit(float x,float y,RoadGrading.Visitor visitor){
        if(style==2){
            // Approximate the legacy curved grid with shared 16-tile pieces.
            int gx=Math.round((x+48*(t.noise(y/360,3,73)-.5f))/spacing),gy=Math.round((y+48*(t.noise(x/360,7,79)-.5f))/spacing);
            int alongX=(int)Math.floor(x/16),alongY=(int)Math.floor(y/16);
            for(int i=-3;i<=3;i++){
                float a=(alongY+i)*16,b=a+16;
                visitor.segment(gx*spacing-48*(t.noise(a/360,3,73)-.5f),a,gx*spacing-48*(t.noise(b/360,3,73)-.5f),b,width/2);
                a=(alongX+i)*16;b=a+16;
                visitor.segment(a,gy*spacing-48*(t.noise(a/360,7,79)-.5f),b,gy*spacing-48*(t.noise(b/360,7,79)-.5f),width/2);
            }return;
        }
        int rx=(int)Math.floor(x/spacing),ry=(int)Math.floor(y/spacing);long k=key(rx,ry);
        var buckets=cache.get(k);if(buckets==null){buckets=build(rx,ry);cache.put(k,buckets);}
        var list=buckets.get(key(Math.floorDiv((int)Math.floor(x),32),Math.floorDiv((int)Math.floor(y),32)));
        if(list!=null)for(var s:list)visitor.segment(s.ax,s.ay,s.bx,s.by,s.radius);
    }
    private Map<Long,List<Segment>> build(int rx,int ry){
        List<Segment> all=new ArrayList<>();
        for(int y=ry-1;y<=ry+1;y++)for(int x=rx-1;x<=rx+1;x++)all.addAll(owner(x,y));
        Map<Long,List<Segment>> result=new HashMap<>();
        for(Segment s:all){
            int halo=earthworks?32:0;
            int x0=Math.max((int)(rx*spacing), (int)Math.floor(Math.min(s.ax,s.bx)-s.radius-halo)),x1=Math.min((int)((rx+1)*spacing), (int)Math.ceil(Math.max(s.ax,s.bx)+s.radius+halo));
            int y0=Math.max((int)(ry*spacing), (int)Math.floor(Math.min(s.ay,s.by)-s.radius-halo)),y1=Math.min((int)((ry+1)*spacing), (int)Math.ceil(Math.max(s.ay,s.by)+s.radius+halo));
            for(int y=Math.floorDiv(y0,32);y<=Math.floorDiv(y1,32);y++)for(int x=Math.floorDiv(x0,32);x<=Math.floorDiv(x1,32);x++)result.computeIfAbsent(key(x,y),ignored->new ArrayList<>()).add(s);
        }return result;
    }
    private List<Segment> owner(int x,int y){
        long ownerKey=key(x,y);List<Segment> saved=owners.get(ownerKey);if(saved!=null)return saved;
        List<Segment> all=new ArrayList<>();
        {
            float[] a=hub(x,y);link(all,a,hub(x+1,y),width,x,y,17);link(all,a,hub(x,y+1),width,x,y,29);
            List<float[]> parents=new ArrayList<>();parents.add(a);int budget=64;
            for(int level=0;level<4&&budget>0;level++){Tier tier=tiers[level];List<float[]> next=new ArrayList<>();if(!rules.on("RoadHierarchy",true)){parents=new ArrayList<>();parents.add(a);}
                int ordinal=0;for(float[] parent:parents)for(int j=0;j<tier.count&&budget-->0;j++){
                    int salt=500+level*130+ordinal++*3;float angle=random(x,y,salt)*6.2831853f;if(tier.angles<3){float unit=tier.angles==1?1.5707963f:.7853982f;angle=Math.round(angle/unit)*unit;}
                    float length=Math.min(spacing*.4f,tier.min+random(x,y,salt+1)*(tier.max-tier.min));
                    float bx=Math.round((parent[0]+(float)Math.cos(angle)*length)/tier.snap)*tier.snap,by=Math.round((parent[1]+(float)Math.sin(angle)*length)/tier.snap)*tier.snap;
                    bx=Math.max(x*spacing+8,Math.min((x+1)*spacing-8,bx));by=Math.max(y*spacing+8,Math.min((y+1)*spacing-8,by));
                    route(all,parent[0],parent[1],bx,by,tier.width,tier.angles);next.add(new float[]{bx,by});
                }parents=next;
            }
            for(int i=0;i<branches;i++){float angle=random(x,y,43+i)*6.2831853f;if(angles<3){float unit=angles==1?1.5707963f:.7853982f;angle=Math.round(angle/unit)*unit;}
                float length=Math.min(branchLength,spacing*.45f)*(.5f+random(x,y,91+i));float[] b={a[0]+(float)Math.cos(angle)*length,a[1]+(float)Math.sin(angle)*length};link(all,a,b,sideWidth,x,y,120+i);
            }
        }
        List<Segment> result=List.copyOf(all);owners.put(ownerKey,result);return result;
    }
    private void link(List<Segment> into,float[] a,float[] b,float w,int x,int y,int salt){
        float mx=(a[0]+b[0])*.5f+(random(x,y,salt)-.5f)*spacing*.25f*curve,my=(a[1]+b[1])*.5f+(random(x,y,salt+1)-.5f)*spacing*.25f*curve;
        leg(into,a[0],a[1],mx,my,w);leg(into,mx,my,b[0],b[1],w);
    }
    private void leg(List<Segment> into,float ax,float ay,float bx,float by,float width){
        route(into,ax,ay,bx,by,width,angles);
    }
    private void route(List<Segment> into,float ax,float ay,float bx,float by,float width,int mode){
        if(rules.integer("RoadPlanner",1,1,2)==2){if(path(into,ax,ay,bx,by,width,mode))return;if(!earthworks)return;plain(into,ax,ay,bx,by,width,mode);return;}
        List<Segment> direct=new ArrayList<>();float x=ax,y=by;
        if(mode==3)direct.add(new Segment(ax,ay,bx,by,width/2));
        else {
            if(mode==2){float distance=Math.min(Math.abs(bx-ax),Math.abs(by-ay));x=ax+Math.signum(bx-ax)*distance;y=ay+Math.signum(by-ay)*distance;}
            direct.add(new Segment(ax,ay,x,y,width/2));direct.add(new Segment(x,y,bx,by,width/2));
        }
        if(followHills){
            float steepest=0;for(Segment s:direct)steepest=Math.max(steepest,ContourPaths.steepest(survey,new ContourPaths.Point(s.ax,s.ay),new ContourPaths.Point(s.bx,s.by)));
            if(steepest>maxSlope*(slopePenalty>0?.55f:1f)){
                // Fast mode compares a few broad bends using heights only. Full
                // water/woodland A* remains an explicit terrain-planner choice.
                List<Segment> best=direct;float bestCost=gradeCost(direct);
                float dx=bx-ax,dy=by-ay,length=(float)Math.hypot(dx,dy);
                if(length>.001f)for(float scale:new float[]{-.18f,.18f,-.4f,.4f}){
                    float offset=Math.max(-80,Math.min(80,length*scale));
                    float mx=(ax+bx)*.5f-dy/length*offset,my=(ay+by)*.5f+dx/length*offset;
                    List<Segment> bend=new ArrayList<>();plain(bend,ax,ay,mx,my,width,mode);plain(bend,mx,my,bx,by,width,mode);
                    float cost=gradeCost(bend);if(cost<bestCost){best=bend;bestCost=cost;}
                }
                if(Float.isFinite(bestCost))into.addAll(best);
                return; // Never replace a failed detour with a cliff climb.
            }
        }
        into.addAll(direct);
    }
    private void plain(List<Segment> into,float ax,float ay,float bx,float by,float w,int mode){
        if(mode==3){into.add(new Segment(ax,ay,bx,by,w/2));return;}
        float x=ax,y=by;
        if(mode==2){float d=Math.min(Math.abs(bx-ax),Math.abs(by-ay));x=ax+Math.signum(bx-ax)*d;y=ay+Math.signum(by-ay)*d;}
        into.add(new Segment(ax,ay,x,y,w/2));into.add(new Segment(x,y,bx,by,w/2));
    }
    private float gradeCost(List<Segment> path){
        float cost=0;for(Segment s:path){
            float grade=ContourPaths.steepest(survey,new ContourPaths.Point(s.ax,s.ay),new ContourPaths.Point(s.bx,s.by));
            if(grade>maxSlope)return Float.POSITIVE_INFINITY;
            cost+=(float)Math.hypot(s.bx-s.ax,s.by-s.ay)*(1+slopePenalty*grade*grade/(maxSlope*maxSlope));
        }return cost;
    }
    private boolean path(List<Segment> into,float ax,float ay,float bx,float by,float width,int mode){
        List<ContourPaths.Point> points=ContourPaths.find(survey,new ContourPaths.Point(ax,ay),new ContourPaths.Point(bx,by),
            rules.integer("RoadPathGrid",12,4,32),mode,followHills?maxSlope:Float.POSITIVE_INFINITY,
            followHills?slopePenalty:0,Math.max(48,Math.min(96,spacing*.2f)));
        if(points.isEmpty())return false;
        for(int i=1;i<points.size();i++){var a=points.get(i-1);var b=points.get(i);into.add(new Segment(a.x(),a.y(),b.x(),b.y(),width/2));}
        return true;
    }
    private record Segment(float ax,float ay,float bx,float by,float radius){boolean near(float x,float y){float dx=bx-ax,dy=by-ay,len=dx*dx+dy*dy;float f=len==0?0:Math.max(0,Math.min(1,((x-ax)*dx+(y-ay)*dy)/len));dx=x-(ax+dx*f);dy=y-(ay+dy*f);return dx*dx+dy*dy<=radius*radius;}}
}
