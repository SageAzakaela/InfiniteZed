package azasgenerator;
import java.util.*;

/** Independent deterministic decorative masks, selected once during generation. */
public final class Details {
    private static final String[] GROUPS={"flowers","leaves","twigs","papers","trash","cracks","blood","sprouts"};
    private static final String[] OPTIONS={"DetailFlowers","DetailLeaves","DetailTwigs","DetailPapers","DetailTrash","DetailCracks","DetailBlood","DetailSprouts"};
    private final Landscape t;private final float[] chances=new float[8];private final String[][] pools=new String[8][];private final float density,scale;private final boolean enabled;private final int cluster;
    public Details(Landscape t,Rules r){this.t=t;enabled=r.on("Details",true);density=r.num("DetailDensity",1,0,3);scale=r.num("DetailScale",55,8,256);cluster=r.integer("DetailCluster",2,1,6);
        float[] defaults={.025f,.05f,.025f,.02f,.015f,.02f,0,.015f};for(int i=0;i<8;i++){chances[i]=r.num(OPTIONS[i],defaults[i],0,.3f);pools[i]=Catalog.pool(GROUPS[i]);}}
    public List<String> at(int x,int y){if(t.commons.town(x,y))return List.of();int drawn=t.design.material('d',x,y,-1,t);if(drawn>=0){if(drawn==0||t.ground(x,y)==0||t.lots.plot(x,y,0)!=null)return List.of();String[] p=pools[drawn-1];return t.lattice(x,y,4715)<.18f?List.of(p[Math.min(p.length-1,(int)(t.lattice(x,y,4716)*p.length))]):List.of();}
        if(!enabled||density<=0)return List.of();int ground=t.ground(x,y);if(ground==0)return List.of();int veg=t.vegetation(x,y,ground);boolean road=t.road(x,y),ruin=t.lots.plot(x,y,0)!=null,wooded=veg>=3&&veg<=5;
        ArrayList<String> out=new ArrayList<>();float mask=.3f+.7f*(Landscape.oldNoise(x/scale,y/scale,t.terrainSeed+697)+1)*.5f;
        for(int i=0;i<8;i++){
            if(chances[i]<=0)continue;
            boolean eligible=switch(i){case 0,7->!road&&!ruin&&ground<=3;case 1,2->wooded&&!road;default->road||ruin;};if(!eligible)continue;
            float clump=t.lattice(Math.floorDiv(x,cluster),Math.floorDiv(y,cluster),660+i);
            if(clump>chances[i]*density*mask*2||t.lattice(x,y,690+i)>.5f)continue;
            String[] pool=pools[i];out.add(pool[Math.min(pool.length-1,(int)(t.lattice(x,y,710+i)*pool.length))]);
            if(out.size()==2)break;
        }return out;
    }
}
