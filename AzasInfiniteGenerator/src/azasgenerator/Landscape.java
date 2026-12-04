package azasgenerator;

import java.util.ArrayList;
import java.util.List;

/** Streaming adaptation of Infinit_x_y_z's terrain bands, fBm and vegetation masks.
 * Normalization is fixed globally, never fitted to a chunk or current viewport.
 */
public final class Landscape extends Terrain {
    private static final int[] TREE_COLOURS={0xb6d688,0x81b764,0x549247,0x346b37,0x22502e,0x143322};
    public static final String[] GROUNDS={"water","dark_grass","medium_grass","light_grass","dirt","sand","dirt_grass"};
    public static final int[] GROUND_COLORS={0x345b76,0x435f35,0x7d934f,0xa5ad6b,0x95744e,0xbfb283,0x8b8853};
    public static final int[] VEG_COLORS={0xcbc69e,0xa0af6a,0x91a65d,0x59763f,0x3d6036,0x25452e,0x687c49};
    public final Rules rules;
    public final boolean localTerrain;
    public final LocalWater localWater;
    public final int hillModel;
    public final float hillRidges,hillValleys,hillMeander;
    public final boolean levelWater;
    public final int terrainSeed,octaves,vegOctaves,mode,treeSpacing;
    public final float terrainScale,persistence,lacunarity,lakeThreshold,dark,medium,light,sand,vegScale,vegPersistence,vegLacunarity,mixed,coverBias,warp,warpScale,contrast,roughness;
    private final float rotation,offsetX,offsetY,beachWidth;
    private final float speckle,treeDensity;
    private final boolean ragging,erosion,vegetationEnabled;
    private final float spawnHill;
    private final List<Layer> groundLayers,vegLayers;
    private final Roads routes;
    public final Lots lots;
    public final Design design;
    public final Commons commons;
    public final Construction construction;
    public final Details details;
    public final ForestProfile forestProfile;
    private final ForestNeighborhood forestNeighborhood;
    private final String[] floorOverrides=new String[7];
    private final String[] roadSurface;
    private final float vegRotation,vegOffsetX,vegOffsetY,vegWarp;
    private final boolean respectTerrain;
    private static final int[] ZONES={59,141,141,217,217,243,59};
    public Landscape(String seed,Rules r){
        super(seed,r.num("BiomeScale",180,32,4096),r.num("Water",.25f,0,.8f),r.num("Hills",48,0,96),r.num("HillScale",128,64,2048),r.num("RoadSpacing",512,256,4096),r.num("RoadWidth",5,2,12),r.num("Temperature",0,-1,1),r.num("Moisture",0,-1,1),r.on("Roads",true),true);
        rules=r;localTerrain=r.on("LocalTerrain",false);hillModel=r.integer("HillModel",1,1,2);hillRidges=r.num("HillRidges",.65f,0,1);hillValleys=r.num("HillValleys",.65f,0,1);hillMeander=r.num("HillMeander",.7f,0,1);
        levelWater=r.on("LevelWater",true);forestProfile=new ForestProfile(r);int s;try{s=Integer.parseInt(this.seed);}catch(NumberFormatException e){s=hash;}terrainSeed=s;
        terrainScale=r.num("TerrainScale",60,16,2048);octaves=r.integer("TerrainOctaves",6,1,8);persistence=r.num("TerrainPersistence",.5f,.1f,.9f);lacunarity=r.num("TerrainLacunarity",2,1.1f,3);
        lakeThreshold=r.num("Water",.25f,0,.65f);dark=r.num("DarkThreshold",.45f,0,1);medium=r.num("MediumThreshold",.7f,0,1);light=r.num("LightThreshold",.8f,0,1);sand=r.num("SandThreshold",.88f,0,1);
        if(lakeThreshold>dark||dark>medium||medium>light||light>sand)throw new IllegalArgumentException("Keep terrain thresholds in order: water, dark grass, medium grass, light grass, sand.");
        vegScale=r.num("VegetationScale",50,16,2048);vegOctaves=r.integer("VegetationOctaves",5,1,8);vegPersistence=r.num("VegetationPersistence",.55f,.1f,.9f);vegLacunarity=r.num("VegetationLacunarity",2,1.1f,3);
        mode=r.integer("VegetationMode",3,1,3);mixed=r.num("MixedWetness",.5f,0,1);coverBias=r.num("CoverBias",0,-.5f,.5f);treeSpacing=r.integer("TreeSpacing",3,1,6);
        forestNeighborhood=r.integer("TreeLayout",1,1,2)==2?new ForestNeighborhood(terrainSeed,r):null;
        warp=r.num("Warp",8,0,128);warpScale=r.num("WarpScale",100,16,2048);rotation=(float)Math.toRadians(r.num("Rotation",0,-360,360));offsetX=r.num("OffsetX",0,-64000,64000);offsetY=r.num("OffsetY",0,-64000,64000);
        beachWidth=r.num("BeachWidth",2,0,8);contrast=r.num("HillContrast",2.1f,.5f,3);roughness=r.num("HillRoughness",.3f,0,1);
        speckle=r.num("Speckle",.006f,0,.1f);treeDensity=r.num("Trees",1,0,2);ragging=r.on("EdgeRagging",true);erosion=r.on("Erosion",true);vegetationEnabled=r.on("Vegetation",true);
        groundLayers=layers(r.text("TerrainLayers",""),6);
        vegLayers=layers(r.text("VegetationLayers","1|0.45|70|4|0.55|2|0|1013|0;2|0.58|60|4|0.55|2|0|2026|6;3|0.62|55|5|0.55|2|0|3039|3;4|0.72|55|5|0.55|2|0|4052|1;5|0.8|50|5|0.55|2|0|5065|1;6|0.86|48|4|0.55|2|0|6078|6"),6);
        vegRotation=(float)Math.toRadians(r.num("VegetationRotation",0,-360,360));vegOffsetX=r.num("VegetationOffsetX",0,-64000,64000);vegOffsetY=r.num("VegetationOffsetY",0,-64000,64000);vegWarp=r.num("VegetationWarp",0,0,128);respectTerrain=r.on("RespectTerrain",true);
        spawnHill=!localTerrain&&levelWater&&lakeThreshold>0?Math.max(rawHeight(SPAWN,SPAWN),lakeThreshold+.06f):rawHeight(SPAWN,SPAWN);
        design=new Design(r);localWater=localTerrain?new LocalWater(this):null;commons=new Commons(this,r,design);
        routes=new Roads(this,r);
        lots=new Lots(this,r);construction=new Construction(this,r);details=new Details(this,r);
        for(int i=1;i<=6;i++){floorOverrides[i]=r.text("Floor"+i,"");if(!floorOverrides[i].isEmpty()&&!Catalog.groundAllowed(floorOverrides[i]))throw new IllegalArgumentException("Choose a vanilla floor from the Palette grid.");}
        roadSurface=Catalog.pool(new String[]{"road_dirt","road_gravel","road_asphalt","road_dark"}[r.integer("RoadSurface",1,1,4)-1]);
    }
    public int revision(){return 2;}
    public float hillContrast(){return contrast;}
    public float hillRoughness(){return roughness;}
    public float hillSpawn(){return spawnHill;}
    // The fallback noise hash and octave progression from the original Python tool.
    private static float value(int x,int y,int seed){int k=x*374761393+y*668265263+seed*(int)2654435761L;k^=k>>>13;k*=1274126177;return (k>>>8)*(1f/16777215f);}
    public static float oldNoise(float x,float y,int seed){int ix=(int)Math.floor(x),iy=(int)Math.floor(y);float a=x-ix,b=y-iy;a=a*a*(3-2*a);b=b*b*(3-2*b);float lo=value(ix,iy,seed)+(value(ix+1,iy,seed)-value(ix,iy,seed))*a,hi=value(ix,iy+1,seed)+(value(ix+1,iy+1,seed)-value(ix,iy+1,seed))*a;return (lo+(hi-lo)*b)*2-1;}
    public static float fbm(float x,float y,float scale,int octaves,float persistence,float lacunarity,int seed){float sum=0,weight=0,amplitude=1,frequency=1/scale;for(int i=0;i<octaves;i++){sum+=oldNoise(x*frequency,y*frequency,seed+i*1013)*amplitude;weight+=amplitude;amplitude*=persistence;frequency*=lacunarity;}return sum/weight;}
    private float sample(float x,float y,float scale,int oct,float persist,float lac,int seed,float amount){
        float dx=x-SPAWN,dy=y-SPAWN,c=(float)Math.cos(rotation),s=(float)Math.sin(rotation);
        x=dx*c-dy*s+offsetX;y=dx*s+dy*c+offsetY;
        if(amount>0){float nx=fbm(x,y,warpScale,2,.5f,2,seed*31+1),ny=fbm(x+133.7f,y-79.4f,warpScale,2,.5f,2,seed*31+2);x+=nx*amount;y+=ny*amount;}
        return clamp(.5f+fbm(x,y,scale,oct,persist,lac,seed)*.9f,0,1);
    }
    private float vegSample(float x,float y,float size,int oct,float persist,float lac,int seed,float amount){
        float dx=x-SPAWN,dy=y-SPAWN,c=(float)Math.cos(vegRotation),s=(float)Math.sin(vegRotation);
        x=dx*c-dy*s+vegOffsetX;y=dx*s+dy*c+vegOffsetY;
        if(amount>0){float nx=fbm(x,y,warpScale,2,.5f,2,seed*31+1),ny=fbm(x+133.7f,y-79.4f,warpScale,2,.5f,2,seed*31+2);x+=nx*amount;y+=ny*amount;}
        return clamp(.5f+fbm(x,y,size,oct,persist,lac,seed)*.9f,0,1);
    }
    public float terrainValue(float x,float y){return sample(x,y,terrainScale,octaves,persistence,lacunarity,terrainSeed,warp);}
    private int groundRaw(float x,float y){
        if(Math.hypot(x-SPAWN,y-SPAWN)<12)return 3;
        float v=terrainValue(x,y);int g=(localTerrain||levelWater?basin(x,y):v<lakeThreshold)?0:v<dark?1:v<medium?2:v<light?3:v<sand||sand>=1?4:5;
        for(Layer l:groundLayers)if(l.matches(x,y,g,this))g=l.type;
        if((localTerrain||levelWater)&&g==0&&!basin(x,y))g=1;
        return g;
    }
    private int naturalGround(int x,int y){
        int g=groundRaw(x,y);if(g==0||Math.hypot(x-SPAWN,y-SPAWN)<12)return g;
        float h=value(x,y,terrainSeed+501);
        if(ragging&&h<.28f){int dx=h<.14f?-1:1;int other=groundRaw(x+dx,y);if(other!=0)g=other;}
        // A beach is measured in tiles from real water, not a wide height band.
        if(beachWidth>0){int d=(int)beachWidth;if(groundRaw(x-d,y)==0||groundRaw(x+d,y)==0||groundRaw(x,y-d)==0||groundRaw(x,y+d)==0)return 5;}
        if(erosion&&h>.85f&&g!=5){int other=groundRaw(x,y+1);if(other!=g&&other!=0)g=6;}
        if(h<speckle)g=6;
        return g;
    }
    public int surveyGround(int x,int y){
        if(commons.town(x,y)||commons.connection(x,y,2))return 3;
        return unreservedGround(x,y);
    }
    int unreservedGround(int x,int y){
        if(design.cleared(x,y))return 3;
        int natural=naturalGround(x,y),g=design.material('g',x,y,natural,this);
        if(g==0&&(localTerrain||levelWater)&&!basin(x,y)&&natural!=0)return natural;
        return g;
    }
    public int ground(int x,int y){if(commons.town(x,y)||commons.connection(x,y,2))return 3;if(construction.prepared(x,y))return 4;int g=surveyGround(x,y);return g==0&&construction.fillsWater(x,y)?4:g;}
    public int surveyVegetation(int x,int y,int g){if(commons.town(x,y)||commons.connection(x,y,2))return 0;if(g==0||design.cleared(x,y))return 0;return design.material('v',x,y,naturalVegetation(x,y,g),this);}
    public int vegetation(int x,int y,int g){return construction.prepared(x,y)?0:surveyVegetation(x,y,g);}
    private int naturalVegetation(int x,int y,int g){
        if(g==0||!vegetationEnabled||Math.hypot(x-SPAWN,y-SPAWN)<12)return 0;
        float bias=!respectTerrain?0:g==1?.18f:g==2?.08f:g==3?-.1f:g==5?-.22f:0;
        float v=vegSample(x,y,vegScale,vegOctaves,vegPersistence,vegLacunarity,terrainSeed+217,vegWarp)+bias+coverBias+moisture*.12f;
        int band=v<.12f?0:v<.28f?1:v<.52f?2:v<.72f?3:v<.88f?4:v<.96f?5:6;
        if(mode==1)return band;
        int layered=0;for(Layer l:vegLayers)if((l.mask==0||(l.mask&(1<<(g-1)))!=0)&&vegSample(x,y,l.scale,l.octaves,l.persistence,l.lacunarity,terrainSeed+l.seed,l.warp+vegWarp)>=l.threshold)layered=l.type;
        if(mode==2)return layered;
        return value(x,y,terrainSeed+701)<mixed?layered:band;
    }
    public int forest(int x,int y){float temp=field(x,y,scale,53)+temperature*.25f;return temp<.43f?0:temp>.58f?2:1;}
    public boolean treeSlot(int x,int y){
        if(treeDensity<=0)return false;
        if(forestNeighborhood!=null)return forestNeighborhood.accepts(x,y);
        float priority=value(x,y,terrainSeed+839);int r=treeSpacing-1;
        for(int dy=-r;dy<=r;dy++)for(int dx=-r;dx<=r;dx++)if((dx!=0||dy!=0)&&dx*dx+dy*dy<treeSpacing*treeSpacing){float q=value(x+dx,y+dy,terrainSeed+839);if(q>priority || q==priority&&(dx<0||dx==0&&dy<0))return false;}
        return true;
    }
    private int paintedRoad(int x,int y){return construction.roads?design.roadType(x,y):design.material('r',x,y,-1,this);}
    public boolean baseRoad(int x,int y){if(commons.connection(x,y,0))return true;if(commons.town(x,y))return false;return (rules.on("RoadEarthworks",false)||surveyGround(x,y)!=0)&&design.material('r',x,y,-1,this)!=0&&roads&&routes.contains(x,y);}
    public boolean lotRoadConflict(int x,int y){if(!construction.roads)return baseRoad(x,y);
        return commons.connectionDistance(x,y)<=construction.shoulder||design.roadDistance(x,y)<=construction.shoulder||roads&&design.roadType(x,y)!=0&&routes.distance(x,y)<=construction.shoulder;
    }
    public boolean road(int x,int y){if(commons.connection(x,y,0))return true;if(commons.town(x,y))return false;int manual=paintedRoad(x,y);return (construction.roads||ground(x,y)!=0)&&(manual>=0?manual>0:baseRoad(x,y)||lots.road(x,y));}
    public float roadDistanceToSurface(float x,float y){float distance=Math.min(commons.connectionDistance(x,y),commons.streetDistance(x,y));int ix=(int)Math.floor(x),iy=(int)Math.floor(y);
        if(commons.town(ix,iy))return distance;
        if(design.roadType(ix,iy)==0)return distance;
        distance=Math.min(distance,design.roadDistance(x,y));if(roads)distance=Math.min(distance,routes.distance(x,y));
        return Math.min(distance,lots.roadDistance(x,y));
    }
    void visitRoads(float x,float y,RoadGrading.Visitor visitor){
        commons.visitRoads(x,y,visitor);int ix=(int)Math.floor(x),iy=(int)Math.floor(y);
        if(commons.town(ix,iy)||design.roadType(ix,iy)==0)return;
        float influence=commons.wildernessRoadInfluence(x,y);
        RoadGrading.Visitor wild=(ax,ay,bx,by,radius,w)->visitor.segment(ax,ay,bx,by,radius,w*influence);
        for(var m:design.marks)if(m.kind()=='r'&&m.type()>0&&m.strength()>0&&m.near(ix,iy,m.radius()+32)){
            int[] a=m.xy();float radius=m.radius()*(float)Math.sqrt(m.strength()/100f);
            for(int i=2;i<a.length;i+=2)wild.segment(a[i-2],a[i-1],a[i],a[i+1],radius);
        }
        if(roads)routes.visit(x,y,wild);lots.visitRoads(x,y,wild);
    }
    public String floorSprite(int x,int y){if(commons.connection(x,y,0))return commons.roadSprite();if(commons.town(x,y))return "floors_exterior_natural_01_0";int g=ground(x,y);if(g==0)return null;int drawn=paintedRoad(x,y);if(drawn>0){String[] pool=Catalog.pool(new String[]{"road_dirt","road_gravel","road_asphalt"}[drawn-1]);return pool[Math.min(pool.length-1,(int)(lattice(x,y,916)*pool.length))];}if(road(x,y))return roadSurface[Math.min(roadSurface.length-1,(int)(lattice(x,y,916)*roadSurface.length))];if(construction.prepared(x,y))return Catalog.pool("road_dirt")[0];String s=floorOverrides[g];return s.isEmpty()?null:s;}
    public String biomeKey(int x,int y){
        if(commons.town(x,y)||commons.connection(x,y,2))return "aig_road";
        if(Math.hypot(x-SPAWN,y-SPAWN)<12)return "aig_clearing";
        int g=ground(x,y);if(g==0)return "aig_water";if(road(x,y))return "aig_road";
        if(construction.prepared(x,y)||lots.plot(x,y,4)!=null||design.cleared(x,y))return "aig_road";
        int v=vegetation(x,y,g);boolean woody=v==1||v>=3&&v<=5;
        if(woody&&!treeSlot(x,y))v=2;
        return "aig2_"+g+"_"+v+"_"+forest(x,y);
    }
    public int biome(float x,float y){int ix=(int)Math.floor(x),iy=(int)Math.floor(y);if(Math.hypot(x-SPAWN,y-SPAWN)<12)return 11;int g=ground(ix,iy);if(g==0)return 0;if(road(ix,iy))return 10;if(g==5)return 1;int v=vegetation(ix,iy,g);return v>=3&&v<=5?2+forest(ix,iy):g==1?7:g>=4?8:v==6?6:5;}
    public int zone(int x,int y){int g=ground(x,y);if(g==0)return 0;if(road(x,y))return 254;int v=vegetation(x,y,g);return v>=3&&v<=5?new int[]{179,217,243}[forest(x,y)]:g==5||g==4?59:ZONES[v];}
    private float rawHeight(float x,float y){
        if(hillModel==2)return Landforms.height(this,x,y);
        float a=noise(x/hillScale,y/hillScale,11)*.7f+noise(x/hillScale*2,y/hillScale*2,12)*(.3f*(1-roughness))+noise(x/hillScale*4,y/hillScale*4,13)*(.3f*roughness);
        return clamp(.5f+(a-.5f)*contrast,0,1);
    }
    private float relief(float x,float y){float base=spawnHill+(rawHeight(x,y)-spawnHill)*smooth(12,40,(float)Math.hypot(x-SPAWN,y-SPAWN));return design.height(x,y,base,this);}
    private boolean basin(float x,float y){
        if(localTerrain)return localWater.water((int)Math.floor(x),(int)Math.floor(y));
        if(lakeThreshold<=0)return design.material('g',(int)x,(int)y,-1,this)==0&&relief(x,y)<.00001f&&relief(x+1,y)<.00001f&&relief(x,y+1)<.00001f&&relief(x+1,y+1)<.00001f;
        // Every corner of a water tile must lie on the shared plane. Use a
        // small margin for CPU/GPU noise rounding at the shoreline.
        float limit=lakeThreshold-.001f;
        if(design.material('g',(int)x,(int)y,-1,this)==0)limit=lakeThreshold+.000001f;
        return relief(x,y)<=limit&&relief(x+1,y)<=limit&&relief(x,y+1)<=limit
            &&relief(x+1,y+1)<=limit&&relief(x+.5f,y+.5f)<=limit;
    }
    public float surveyHeight(float x,float y){
        if(localTerrain)return localWater.height(x,y,backgroundHeight(x,y));
        float h=relief(x,y);
        if(levelWater&&lakeThreshold>0){float above=Math.max(0,h-lakeThreshold);h=lakeThreshold+above*smooth(0,.06f,above);}
        return amplitude*h;
    }
    public float backgroundHeight(float x,float y){return amplitude*relief(x,y);}
    public float waterLevel(float x,float y){return localTerrain?localWater.level(x,y):amplitude*lakeThreshold;}
    public float height(float x,float y){return construction.height(x,y);}
    private int previewSample(int px,int y,int step,int mode){
        int g=mode==1?0:ground(px,y),v=(mode==0||mode==3||mode==7)?vegetation(px,y,g):0,color=GROUND_COLORS[g];
            if(mode==1){
                float h=height(px,y),slope=(height(px-step,y-step)-height(px+step,y+step))/Math.max(2,step*2);
                int n=(int)clamp(50+h/Math.max(amplitude,.001f)*175+slope*60,25,245);
                color=n<<16|n<<8|n;
            }
            else if(mode==3)color=g==0?GROUND_COLORS[0]:VEG_COLORS[v];
            else if(mode==0&&g!=0&&g!=5){int c=VEG_COLORS[v];color=blend(color,c,v>=3?.7f:.25f);}
            if(mode==4){
                float h=height(px,y)/Math.max(amplitude,.001f),slope=(height(px-step,y-step)-height(px+step,y+step))/Math.max(2,step*2);
                int n=(int)clamp(28+h*68+slope*35,18,118);
                color=road(px,y)?0xc1a688:g==0?GROUND_COLORS[0]:n<<16|(n+12)<<8|n;
            }
            else if(mode==5)color=lots.plot(px,y,0)!=null?0xc57756:road(px,y)?0x817563:0x172920;
            else if(mode==6)color=details.at(px,y).isEmpty()?0x172920:0xd5b567;
            else if(mode==7 && g!=0){
                float[] chance={0,.16f,0,.45f,.7f,.92f,0};
                // Planning estimate; native selection also accounts for tile-group
                // fit. Use the real spacing mask, never just the vegetation band.
                boolean tree=treeSlot(px,y)&&value(px,y,terrainSeed+841)<Math.min(.98f,chance[v]*treeDensity);
                float plants=rules.num("Plants",1,0,3),bushes=rules.num("Bushes",1,0,3);
                color=blend(GROUND_COLORS[g],VEG_COLORS[2],clamp(plants*.10f,0,.4f));
                if(value(px,y,terrainSeed+843)<Math.min(.4f,(v==6?.13f:.008f)*bushes))color=0x79904a;
                if(tree)color=TREE_COLOURS[forestProfile.choose(value(px,y,terrainSeed+847))];
                if(Math.hypot(px-SPAWN,y-SPAWN)<12||lots.plot(px,y,4)!=null)color=GROUND_COLORS[g];
                if(road(px,y))color=0xc1a688;
            }
            else if(mode!=1&&g!=0&&road(px,y))color=0xc1a688;
            Lots.Plot drawn=(mode==0||mode==5)?lots.plot(px,y,0):null;
            if((mode==0||mode==5)&&drawn!=null){color=0xc57756;
                if(drawn.building().name().startsWith("Drawn ")&&step<=2){var bld=drawn.building();int lx=px-drawn.x(),ly=y-drawn.y(),room=bld.rooms()[0][ly*bld.width()+lx];color=new int[]{0xbd9b72,0x7caaad,0xc5b580,0x96a894}[(room-1)%4];
                    for(var tile:bld.columns().getOrDefault(Catalog.key(lx,ly),List.of()))if(tile.z()==0){if(tile.kind().equals("furniture"))color=0x374640;else if(tile.kind().equals("door"))color=0xead7b6;}
                }
            }
            if(mode!=1&&!design.marks.isEmpty()&&!design.barriers(px,y).isEmpty())color=0xe6ce96;
            if(mode!=1&&commons.town(px,y))color=commons.connection(px,y,0)?0x686b69:commons.hamlet(px,y)?0xc3b881:0xbb8e67;
        return color;
    }
    public String row(int x,int y,int step,int width,int mode){
        StringBuilder b=new StringBuilder();int last=-1,run=0;
        for(int i=0;i<width;i++){int color=previewSample(x+i*step,y,step,mode);
            if(color==last)run++;else{if(run>0)b.append(run).append(':').append(last).append(';');last=color;run=1;}
        }return b.append(run).append(':').append(last).append(';').toString();
    }
    @Override public int previewColor(int x,int y,int footprint,int mode){return previewSample(x,y,Math.max(1,footprint),mode);}
    @Override public int previewRoadInk(int color,float x,float y,float footprint,int mode){
        if(mode==1||footprint<=1)return color;
        int ix=(int)Math.floor(x),iy=(int)Math.floor(y);
        // Water-only pixels must not invent unconstructed crossings.
        if(!construction.roads&&ground(ix,iy)==0)return color;
        float distance=roadDistanceToSurface(x,y);
        float coverage=clamp(.5f-distance/footprint,0,1);
        if(coverage<=0)return color;
        int ink=commons.town(ix,iy)?0x686b69:mode==5?0x817563:0xc1a688;
        return blend(color,ink,coverage);
    }
    private static int blend(int a,int b,float amount){int out=0;for(int shift=0;shift<=16;shift+=8)out|=(int)(((a>>shift)&255)*(1-amount)+((b>>shift)&255)*amount)<<shift;return out;}
    private record Layer(int type,float threshold,float scale,int octaves,float persistence,float lacunarity,float warp,int seed,int mask){
        boolean matches(float x,float y,int ground,Landscape t){return (mask==0||(ground>0&&(mask&(1<<(ground-1)))!=0))&&t.sample(x,y,scale,octaves,persistence,lacunarity,t.terrainSeed+seed,warp)>=threshold;}
    }
    private static List<Layer> layers(String encoded,int maxType){
        List<Layer> result=new ArrayList<>();if(encoded.isBlank())return result;
        if(encoded.length()>4096)throw new IllegalArgumentException("Layer settings too long");
        for(String row:encoded.split(";")){if(result.size()>=10)throw new IllegalArgumentException("Use at most ten layers per stack");String[] a=row.split("\\|");if(a.length!=9)throw new IllegalArgumentException("Invalid landscape layer");
            float[] n=new float[9];for(int i=0;i<9;i++){n[i]=Float.parseFloat(a[i]);if(!Float.isFinite(n[i]))throw new IllegalArgumentException("Non-finite layer setting");}
            if(n[0]<0||n[0]>maxType||n[1]<0||n[1]>1||n[2]<16||n[2]>2048||n[3]<1||n[3]>8||n[4]<.1||n[4]>.9||n[5]<1.1||n[5]>3||n[6]<0||n[6]>128||n[7]<-1000000||n[7]>1000000||n[8]<0||n[8]>63)throw new IllegalArgumentException("Layer value outside supported range");
            result.add(new Layer((int)n[0],n[1],n[2],(int)n[3],n[4],n[5],n[6],(int)n[7],(int)n[8]));
        }return List.copyOf(result);
    }
}
