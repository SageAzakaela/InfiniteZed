package iwtest;
import azasgenerator.*;
import java.lang.reflect.*;
import java.nio.FloatBuffer;
import java.util.*;
import org.lwjgl.system.MemoryUtil;
import zombie.iso.IsoWorld;

public final class MeshCheck {
    private static void check(boolean ok,String message){if(!ok)throw new AssertionError(message);}
    public static void run()throws Exception{
        Terrain previous=World.terrain;String map=IsoWorld.instance.getMap();
        try{
            World.configureV2("floor joins","Hills=96\nHillScale=64\nWater=0\nLots=false\nRoads=false");
            var rectangles=Class.forName("viewpoint.world.FloorSpans").getDeclaredMethod("rectangles",boolean[].class,int[].class,int[].class);rectangles.setAccessible(true);
            boolean[] present=new boolean[64];Arrays.fill(present,true);int[] groups=new int[64],out=new int[256];
            IsoWorld.instance.setMap("Muldraugh, KY");check((int)rectangles.invoke(null,present,groups,out)==1,"Unrelated floor batching changed");
            IsoWorld.instance.setMap(World.MAP);int units=(int)rectangles.invoke(null,present,groups,out);check(units==64,"Hill floors still merged: count="+units+" enabled="+azasgeneratorhills.FloorMesh.enabled()+" amplitude="+World.terrain.amplitude+" rect="+Arrays.toString(Arrays.copyOf(out,8)));
            for(int i=0;i<64;i++)check(out[i*4]==i%8&&out[i*4+1]==i/8&&out[i*4+2]==i%8+1&&out[i*4+3]==i/8+1,"Non-unit floor cell");
            present[17]=false;present[33]=false;check((int)rectangles.invoke(null,present,groups,out)==62,"Floor holes filled");
            float originalGap=0,span=0,minimum=Float.MAX_VALUE,maximum=-1;
            for(int y=31000;y<31512;y+=8)for(int x=31000;x<31512;x+=8){
                float a=World.terrain.height(x,y),b=World.terrain.height(x+8,y),mid=World.terrain.height(x+4,y);
                originalGap=Math.max(originalGap,Math.abs(mid-(a+b)*.5f));minimum=Math.min(minimum,a);maximum=Math.max(maximum,a);
            }
            span=maximum-minimum;check(originalGap>.05,"Did not reproduce a curved floor T-junction");check(span>50,"High relief was clamped");
            Method boxes=Class.forName("viewpoint.far.FarMesher").getDeclaredMethod("boxes",short[].class,int.class,int.class,float.class,float.class,float.class,boolean.class);boxes.setAccessible(true);
            FloatBuffer far=(FloatBuffer)boxes.invoke(null,new short[256*256],256,1,0f,0f,0f,true);
            try{
                check(far.remaining()>24&&far.remaining()<100000,"Unbounded far-floor refinement: "+far.remaining());
                Set<Integer> edge=new HashSet<>();for(int i=0;i<far.limit();i+=4)if(far.get(i+1)==0)edge.add(Math.round(far.get(i)));
                for(int i=0;i<=256;i++)check(edge.contains(i),"Missing far/near shared edge vertex: "+i);
                for(int i=0;i<far.limit();i++)check(Float.isFinite(far.get(i)),"Invalid far vertex");
            }finally{MemoryUtil.memFree(far);}
            short[] raised=new short[64];for(int i=0;i<64;i++)raised[i]=(short)(i%8<4?8:0);
            far=(FloatBuffer)boxes.invoke(null,raised,8,1,0f,0f,0f,true);
            try{for(int i=0;i<far.limit();i+=12)if(far.get(i+3)!=0)
                for(int j=0;j<3;j++)for(int k=j+1;k<3;k++)check(Math.hypot(far.get(i+j*4)-far.get(i+k*4),far.get(i+j*4+1)-far.get(i+k*4+1))<=1.0001,"Far wall edge does not follow roof grid");
            }finally{MemoryUtil.memFree(far);}
            IsoWorld.instance.setMap("Muldraugh, KY");far=(FloatBuffer)boxes.invoke(null,new short[64],8,1,0f,0f,0f,true);
            try{check(far.remaining()==24,"Unrelated far mesh altered");}finally{MemoryUtil.memFree(far);}
            System.out.println("PASS: actual loader refines baked floors without filling holes; far perimeters and sides meet at unit vertices, bounded distant mesh; reproduced old gap="+originalGap+", highland relief="+span);
        }finally{World.terrain=previous;IsoWorld.instance.setMap(map);}
    }
}
