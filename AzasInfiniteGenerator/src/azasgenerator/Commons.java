package azasgenerator;

import java.util.*;

/** One immutable owner for each town block. Lua blocks never cross a cell.
 * The same field drives native terrain, the editor, and the town worker. */
public final class Commons {
    public static final int ORIGIN=32768;
    private final Terrain terrain;
    private final int spacing,minSize,maxSize,width,surface;
    private final float chance;
    private final boolean enabled,links;
    private final Set<Long> authoredCells=new HashSet<>();
    private final Set<Long> authoredBlocks=new HashSet<>();
    private final TownLinks townLinks;
    private final Hamlets hamlets;
    private volatile BlockLayout layout;
    private final Rules rules;
    private final boolean irregular;
    private final float edgeVariation;
    private final Map<Long,Set<Long>> regions=new LinkedHashMap<>(32,.75f,true){protected boolean removeEldestEntry(Map.Entry<Long,Set<Long>> e){return size()>64;}};
    private final Map<Long,List<BlockLayout.Block>> nearby=new LinkedHashMap<>(64,.75f,true){protected boolean removeEldestEntry(Map.Entry<Long,List<BlockLayout.Block>> e){return size()>512;}};
    public Commons(Terrain terrain,Rules rules,Design design){
        this.terrain=terrain;
        this.rules=rules;
        spacing=256*rules.integer("TownSpacing",6,4,16);
        minSize=rules.integer("TownSizeMin",1,1,3);
        maxSize=rules.integer("TownSizeMax",2,1,3);
        if(minSize>maxSize)throw new IllegalArgumentException("Town size minimum exceeds maximum");
        chance=rules.num("TownFrequency",.70f,0,1);
        enabled=rules.on("Towns",false);links=rules.on("TownConnections",true);
        width=rules.integer("Town_RoadWidth",6,4,12);
        surface=rules.integer("Town_Roads",1,1,4);
        irregular=rules.integer("TownShape",1,1,2)==2;
        layout=irregular||rules.on("LotEarthworks",false)||rules.on("RoadEarthworks",false)?new BlockLayout(terrain.seed,rules):null;
        edgeVariation=rules.num("TownEdgeVariation",.55f,0,1);
        townLinks=enabled&&links&&rules.integer("TownLinkStyle",1,1,2)==2?
            new TownLinks((Landscape)terrain,spacing,maxSize*256,width,rules.num("TownLinkBend",.65f,0,1)):null;
        hamlets=enabled&&links&&rules.on("Hamlets",false)?new Hamlets((Landscape)terrain,this,rules,spacing,maxSize*256,townLinks):null;
        boolean compact=rules.on("CompactTownReservations",false);
        if(compact&&layout==null)layout=new BlockLayout(terrain.seed,rules);
        // Reserve whole affected blocks: native and Lua never share ownership.
        // Legacy recipes retain the original whole-cell reservation.
        for(Design.Mark mark:design.marks)if(mark.kind()=='l'){
            if(compact){
                for(int y=Math.max(0,mark.y0()-4);y<=Math.min(64255,mark.y1()+4);y++)
                    for(int x=Math.max(0,mark.x0()-4);x<=Math.min(64255,mark.x1()+4);x++){
                        var b=layout.at(x,y);authoredBlocks.add(key(b.x(),b.y()));
                    }
            }else for(int cy=(mark.y0()-4)>>8;cy<=(mark.y1()+4)>>8;cy++)
                for(int cx=(mark.x0()-4)>>8;cx<=(mark.x1()+4)>>8;cx++)authoredCells.add(key(cx,cy));
            for(int y=mark.y0()-3;y<=mark.y1()+3;y++)for(int x=mark.x0()-3;x<=mark.x1()+3;x++)
                if(connection(x,y,2))throw new IllegalArgumentException("Move this drawn building off the connecting road, or disable Town connections.");
        }
    }
    private static long key(int x,int y){return ((long)x<<32)^(y&0xffffffffL);}
    public synchronized boolean town(int x,int y){return city(x,y)||hamlet(x,y);}
    public synchronized boolean hamlet(int x,int y){return hamlets!=null&&hamlets.contains(x,y);}
    synchronized boolean available(BlockLayout.Block b){return !authoredCells.contains(key(b.x()>>8,b.y()>>8))&&!authoredBlocks.contains(key(b.x(),b.y()));}
    synchronized List<BlockLayout.Block> hamletSites(int rx,int ry){return hamlets==null?List.of():hamlets.sites(rx,ry);}
    synchronized boolean city(int x,int y){
        if(!enabled||x<0||y<0||x>=64256||y>=64256||authoredCells.contains(key(x>>8,y>>8)))return false;
        if(!authoredBlocks.isEmpty()){var b=layout.at(x,y);if(authoredBlocks.contains(key(b.x(),b.y())))return false;}
        int rx=Math.floorDiv(x-ORIGIN,spacing),ry=Math.floorDiv(y-ORIGIN,spacing);
        if((rx!=0||ry!=0)&&terrain.lattice(rx,ry,9101)>=chance)return false;
        int w=minSize+(int)(terrain.lattice(rx,ry,9102)*(maxSize-minSize+1));
        int h=minSize+(int)(terrain.lattice(rx,ry,9103)*(maxSize-minSize+1));
        if(Math.floorMod(x-ORIGIN,spacing)>=w*256||Math.floorMod(y-ORIGIN,spacing)>=h*256)return false;
        if(!irregular)return true;
        long region=key(rx,ry);Set<Long> blocks=regions.get(region);
        if(blocks==null){blocks=shape(rx,ry,w,h);regions.put(region,blocks);}
        var block=layout.at(x,y);return blocks.contains(key(block.x(),block.y()));
    }
    private Set<Long> shape(int rx,int ry,int w,int h){
        int ox=ORIGIN+rx*spacing,oy=ORIGIN+ry*spacing;
        List<Integer> xs=new ArrayList<>(),ys=new ArrayList<>();
        for(int c=0;c<w&&ox/256+c<251;c++){if(ox/256+c<0)continue;int at=ox+c*256;for(int n:layout.axis(0,ox/256+c)){xs.add(at);at+=n;}}
        for(int c=0;c<h&&oy/256+c<251;c++){if(oy/256+c<0)continue;int at=oy+c*256;for(int n:layout.axis(1,oy/256+c)){ys.add(at);at+=n;}}
        int nx=xs.size(),ny=ys.size();boolean[][] land=new boolean[ny][nx];
        if(nx==0||ny==0)return Set.of();
        float phase=terrain.lattice(rx,ry,9211)*6.2831853f;
        for(int j=0;j<ny;j++)for(int i=0;i<nx;i++){
            var b=layout.at(xs.get(i),ys.get(j));
            double dx=(b.x()+b.w()*.5-ox-w*128)/(w*136.0),dy=(b.y()+b.h()*.5-oy-h*128)/(h*136.0),angle=Math.atan2(dy,dx);
            double radius=.9+edgeVariation*(.22*Math.sin(angle*3+phase)+.12*Math.sin(angle*5-phase));
            land[j][i]=Math.hypot(dx,dy)<radius;
        }
        // Anchor to the regional junction and join the centre, then keep only
        // connected blocks. Never slice a building at a cosmetic noise boundary.
        int cx=nx/2,cy=ny/2;for(int i=0;i<=cx;i++)land[0][i]=true;for(int j=0;j<=cy;j++){land[j][0]=true;land[j][cx]=true;}
        if(nx>1&&ny>1)land[ny-1][nx-1]=false;
        Set<Long> out=new HashSet<>();boolean[][] visited=new boolean[ny][nx];ArrayDeque<int[]> queue=new ArrayDeque<>();queue.add(new int[]{0,0});
        while(!queue.isEmpty()){int[] p=queue.removeFirst();int i=p[0],j=p[1];if(i<0||j<0||i>=nx||j>=ny||visited[j][i]||!land[j][i])continue;
            visited[j][i]=true;out.add(key(xs.get(i),ys.get(j)));queue.add(new int[]{i+1,j});queue.add(new int[]{i-1,j});queue.add(new int[]{i,j+1});queue.add(new int[]{i,j-1});}
        return Set.copyOf(out);
    }
    synchronized BlockLayout.Block blockAt(int x,int y){if(x<0||y<0||x>=64256||y>=64256)return null;if(layout==null)layout=new BlockLayout(terrain.seed,rules);return layout.at(x,y);}
    synchronized List<BlockLayout.Block> nearbyBlocks(float x,float y){
        if(!enabled)return List.of();int bx=Math.floorDiv((int)Math.floor(x),32),by=Math.floorDiv((int)Math.floor(y),32);long key=key(bx,by);
        List<BlockLayout.Block> found=nearby.get(key);if(found!=null)return found;
        Map<Long,BlockLayout.Block> blocks=new LinkedHashMap<>();
        // A 32-tile halo covers every allowed earthwork blend distance.
        for(int yy=by*32-32;yy<=(by+1)*32+32;yy+=8)for(int xx=bx*32-32;xx<=(bx+1)*32+32;xx+=8){
            if(!town(xx,yy))continue;var block=blockAt(xx,yy);if(block!=null)blocks.put(key(block.x(),block.y()),block);
        }
        found=List.copyOf(blocks.values());nearby.put(key,found);return found;
    }
    float streetDistance(float x,float y){float result=Float.POSITIVE_INFINITY;
        for(var b:nearbyBlocks(x,y)){
            if(hamlet(b.x(),b.y()))continue;
            result=Math.min(result,rectDistance(x,y,b.x(),b.y(),b.x()+b.w(),b.y()+width));
            result=Math.min(result,rectDistance(x,y,b.x(),b.y(),b.x()+width,b.y()+b.h()));
        }return result;
    }
    private static float rectDistance(float x,float y,float x0,float y0,float x1,float y1){return (float)Math.hypot(Math.max(0,Math.max(x0-x,x-x1)),Math.max(0,Math.max(y0-y,y-y1)));}
    void visitRoads(float x,float y,RoadGrading.Visitor visitor){
        if(enabled&&links){
            if(townLinks!=null)townLinks.visit(x,y,visitor);
            else {
                float cx=ORIGIN+Math.round((x-ORIGIN-width*.5f)/spacing)*spacing+width*.5f;
                float cy=ORIGIN+Math.round((y-ORIGIN-width*.5f)/spacing)*spacing+width*.5f;
                int px=(int)Math.floor((x-ORIGIN)/spacing),py=(int)Math.floor((y-ORIGIN)/spacing);
                visitor.segment(cx,ORIGIN+py*spacing,cx,ORIGIN+(py+1)*spacing,width*.5f);
                visitor.segment(ORIGIN+px*spacing,cy,ORIGIN+(px+1)*spacing,cy,width*.5f);
            }
        }
        for(var b:nearbyBlocks(x,y)){
            if(hamlet(b.x(),b.y()))continue;
            visitor.segment(b.x(),b.y()+width*.5f,b.x()+b.w(),b.y()+width*.5f,width*.5f);
            visitor.segment(b.x()+width*.5f,b.y(),b.x()+width*.5f,b.y()+b.h(),width*.5f);
        }
    }
    float wildernessRoadInfluence(float x,float y){
        float distance=Float.POSITIVE_INFINITY;
        for(var b:nearbyBlocks(x,y))distance=Math.min(distance,rectDistance(x,y,b.x(),b.y(),b.x()+b.w(),b.y()+b.h()));
        return distance>=16?1:Terrain.smooth(0,16,distance);
    }
    public boolean connection(int x,int y,int pad){
        if(!enabled||!links)return false;
        if(townLinks!=null)return townLinks.distance(x+.5f,y+.5f)<pad;
        int dx=Math.floorMod(x-ORIGIN,spacing),dy=Math.floorMod(y-ORIGIN,spacing);
        return dx<width+pad||dx>=spacing-pad||dy<width+pad||dy>=spacing-pad;
    }
    float connectionDistance(float x,float y){if(!enabled||!links)return Float.POSITIVE_INFINITY;
        if(townLinks!=null)return Math.max(0,townLinks.distance(x,y));
        float dx=x-ORIGIN-(float)Math.floor((x-ORIGIN)/spacing)*spacing,dy=y-ORIGIN-(float)Math.floor((y-ORIGIN)/spacing)*spacing;
        return Math.max(0,Math.min(Math.min(dx-width,spacing-dx),Math.min(dy-width,spacing-dy)));
    }
    public String roadSprite(){return new String[]{"floors_exterior_street_01_16","floors_exterior_street_01_0","floors_exterior_tilesandstone_01_4","blends_street_01_48"}[surface-1];}
}
