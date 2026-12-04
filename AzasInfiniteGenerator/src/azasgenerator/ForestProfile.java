package azasgenerator;

/** Starting sizes only. Saplings have their own share, outside adult bounds. */
public final class ForestProfile {
    private final float[] weights=new float[6];
    public ForestProfile(Rules r){
        int min=r.integer("TreeMinSize",2,1,5),max=r.integer("TreeMaxSize",4,1,5);
        if(min>max)throw new IllegalArgumentException("Minimum tree size must not exceed maximum tree size.");
        float age=r.num("ForestAge",60,0,100)/100f,mix=r.num("ForestAgeMix",55,0,100)/100f;
        weights[0]=r.num("SaplingShare",.12f,0,1);
        // Keep old saves/presets that supply only JumboTrees readable. New UI
        // settings always supply ForestAge and use the full size distribution.
        if(r.text("ForestAge","").isEmpty()&&!r.text("JumboTrees","").isEmpty()){
            float jumbo=r.num("JumboTrees",.08f,0,.8f);
            weights[0]=0;weights[1]=(1-jumbo)*.5f;weights[2]=(1-jumbo)*.5f;weights[3]=jumbo;return;
        }
        float centre=Math.max(min,Math.min(max,1+age*4)),sum=0;
        if(mix==0){weights[Math.round(centre)]=1-weights[0];return;}
        float spread=.12f+mix*1.75f;
        for(int i=min;i<=max;i++){float d=(i-centre)/spread;weights[i]=(float)Math.exp(-.5f*d*d);sum+=weights[i];}
        for(int i=min;i<=max;i++)weights[i]=weights[i]/sum*(1-weights[0]);
    }
    public float weight(int size){return weights[size];}
    public int choose(float roll){float total=0;int last=0;for(int i=0;i<weights.length;i++){if(weights[i]>0)last=i;total+=weights[i];if(roll<total)return i;}return last;}
    public String encoded(){StringBuilder s=new StringBuilder();for(float w:weights)s.append(w).append(';');return s.toString();}
}
