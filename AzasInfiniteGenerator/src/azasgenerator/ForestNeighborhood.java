package azasgenerator;

/** An order-independent canopy mask. A candidate can share its four edges,
 * but every accepted trunk retains the requested number of open edges.
 * Native biome/object selection can only remove trees from this mask. */
final class ForestNeighborhood {
    private static final int[] DX={-1,1,0,0},DY={0,0,-1,1};
    private final int seed,neighbors;
    private final float variation;
    ForestNeighborhood(int seed,Rules r){this.seed=seed;neighbors=r.integer("TreeNeighbors",2,0,3);variation=r.num("ForestPatchiness",.7f,0,1);}
    private float rank(int x,int y){int h=x*374761393+y*668265263+(seed+2917)*(int)2654435761L;h^=h>>>13;h*=1274126177;return (h>>>8)*(1f/16777215f);}
    private boolean candidate(int x,int y){return rank(x,y)<.72f;}
    private boolean grove(int x,int y){
        // Broad forest character and smaller groves vary continuously across
        // chunk boundaries. No regular trunk spacing or chunk-local RNG.
        float region=Landscape.oldNoise(x/256f,y/256f,seed+2903);
        float grove=Landscape.oldNoise(x/28f,y/28f,seed+2909);
        return rank(x+7919,y-4051)<Terrain.clamp(.72f+variation*(region*.9f+grove*.7f),.05f,1);
    }
    private boolean bans(int cx,int cy,int x,int y){
        if(!candidate(cx,cy))return false;
        int better=0;float priority=rank(x,y);
        for(int i=0;i<4;i++){int nx=cx+DX[i],ny=cy+DY[i];if(nx==x&&ny==y||!candidate(nx,ny))continue;
            float other=rank(nx,ny);
            if(other>priority||other==priority&&(nx<x||nx==x&&ny<y))better++;
        }
        return better>=neighbors;
    }
    boolean accepts(int x,int y){
        if(!candidate(x,y)||!grove(x,y))return false;
        if(neighbors==0){float own=rank(x,y);for(int i=0;i<4;i++){
            int nx=x+DX[i],ny=y+DY[i];float other=rank(nx,ny);
            if(candidate(nx,ny)&&(other>own||other==own&&(nx<x||nx==x&&ny<y)))return false;
        }return true;}
        for(int i=0;i<4;i++)if(bans(x+DX[i],y+DY[i],x,y))return false;
        return true;
    }
}
