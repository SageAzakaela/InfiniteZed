package azasgenerator;

/** Stateless world-coordinate field. No chunk-local normalization or mutable RNG. */
public class Terrain {
    public static final int VERSION=2, SPAWN=32771;
    public static final String[] NAMES={"Lake","Shore","Pine woods","Birch woods","Mixed hardwoods","Meadow","Wildflowers","Wetland","Dry scrub","Overgrown woods","Dirt road","Spawn clearing"};
    public static final String[] KEYS={"aig_water","aig_sand","aig_pine","aig_birch","aig_maple","aig_meadow","aig_flowers","aig_wetland","aig_scrub","aig_overgrown","aig_road","aig_clearing"};
    public static final int[] COLORS={0x345b76,0xb9ae82,0x27443b,0x779369,0x4b7050,0x8d9c60,0xb1a17c,0x577974,0xa49a75,0x354f3b,0xb3a48b,0xd3c798};
    public final String seed;
    public final int hash;
    public final float scale,water,amplitude,hillScale,roadSpacing,roadWidth,temperature,moisture;
    public final boolean roads;
    public Terrain(String seed,float scale,float water,float amplitude,float hillScale,float roadSpacing,float roadWidth,float temperature,float moisture,boolean roads) {
        this(seed,scale,water,amplitude,hillScale,roadSpacing,roadWidth,temperature,moisture,roads,false);
    }
    protected Terrain(String seed,float scale,float water,float amplitude,float hillScale,float roadSpacing,float roadWidth,float temperature,float moisture,boolean roads,boolean modern) {
        this.seed=seed==null || seed.isBlank()?"Azakaela's wilderness":seed;
        hash=this.seed.hashCode();this.scale=clamp(scale,96,4096);this.water=clamp(water,modern?0:0.05f,.65f);
        this.amplitude=clamp(amplitude,0,modern?96:24);this.hillScale=clamp(hillScale,modern?64:96,2048);
        this.roadSpacing=clamp(roadSpacing,256,4096);this.roadWidth=clamp(roadWidth,2,12);
        this.temperature=clamp(temperature,-1,1);this.moisture=clamp(moisture,-1,1);this.roads=roads;
    }
    static float clamp(float v,float a,float b){return Float.isFinite(v)?Math.max(a,Math.min(b,v)):a;}
    public static float smooth(float a,float b,float x){float t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t);}
    static int mix(int n){n^=n>>>16;n*=0x7feb352d;n^=n>>>15;n*=0x846ca68b;return n^(n>>>16);}
    float lattice(int x,int y,int salt){return (mix(x*0x1f123bb5 ^ y*0x5f356495 ^ hash ^ salt)>>>8)*(1f/16777216f);}
    public float noise(float x,float y,int salt){int ix=(int)Math.floor(x),iy=(int)Math.floor(y);float u=x-ix,v=y-iy;u=u*u*(3-2*u);v=v*v*(3-2*v);float a=lattice(ix,iy,salt),b=lattice(ix+1,iy,salt),c=lattice(ix,iy+1,salt),d=lattice(ix+1,iy+1,salt);return (a+(b-a)*u)*(1-v)+(c+(d-c)*u)*v;}
    public float field(float x,float y,float s,int salt){return noise(x/s,y/s,salt)*.57f+noise(x/s*2,y/s*2,salt+1)*.29f+noise(x/s*4,y/s*4,salt+2)*.14f;}
    public float land(float x,float y){float a=field(x,y,hillScale,11);float t=smooth(18,56,(float)Math.hypot(x-SPAWN,y-SPAWN));return .65f*(1-t)+a*t;}
    public float height(float x,float y){float a=Math.max(0,(land(x,y)-water)/(1-water));return amplitude*a*a;}
    public float roadDistance(float x,float y){float nx=x+48*(noise(y/360,3,73)-.5f),ny=y+48*(noise(x/360,7,79)-.5f);float dx=Math.abs(nx/roadSpacing-(float)Math.floor(nx/roadSpacing+.5f))*roadSpacing,dy=Math.abs(ny/roadSpacing-(float)Math.floor(ny/roadSpacing+.5f))*roadSpacing;return Math.min(dx,dy);}
    public int biome(float x,float y){float dist=(float)Math.hypot(x-SPAWN,y-SPAWN);if(dist<12)return 11;float h=land(x,y);if(h<water)return 0;if(h<water+.028f)return 1;
        if(roads && roadDistance(x,y)<roadWidth/2)return 10;
        float wx=x+scale*.28f*(noise(x/scale,y/scale,31)-.5f),wy=y+scale*.28f*(noise(x/scale,y/scale,37)-.5f);
        float wet=field(wx,wy,scale,43)+moisture*.2f,temp=field(wx,wy,scale,53)+temperature*.25f,cover=field(wx,wy,scale*.62f,61);
        if(wet>.64f && h<water+.18f)return 7;if(wet<.3f)return 8;if(cover<.4f)return temp>.48f?6:5;
        if(wet>.62f && cover>.57f)return 9;if(temp<.43f)return 2;if(temp>.58f)return 4;return 3;
    }
    public String biomeKey(int x,int y){return KEYS[biome(x,y)];}
    public int zone(int x,int y){int b=biome(x,y);return b==0?0:b==2?179:b==3?217:b==4||b==9?243:b==10?254:b==5||b==6||b==11?141:59;}
    public int revision(){return 1;}
    public float hillContrast(){return 1;}
    public float hillRoughness(){return 1;}
    public float hillSpawn(){return .5f;}
    public int previewColor(int x,int y,int footprint,int mode){String r=row(x,y,Math.max(1,footprint),1,mode);return Integer.parseInt(r.substring(r.indexOf(':')+1,r.indexOf(';')));}
    public int previewRoadInk(int color,float x,float y,float footprint,int mode){return color;}
    public String row(int x,int y,int step,int width,int mode){StringBuilder out=new StringBuilder();int previous=-1,run=0;for(int i=0;i<width;i++){int b=biome(x+i*step,y),c=COLORS[b];if(mode==1){int v=(int)(40+Math.min(1,height(x+i*step,y)/Math.max(amplitude,.001f))*210);v=v/12*12;c=b==0?COLORS[0]:(v<<16|v<<8|v);}if(c==previous){run++;}else{if(run>0)out.append(run).append(':').append(previous).append(';');previous=c;run=1;}}return out.append(run).append(':').append(previous).append(';').toString();}
}
