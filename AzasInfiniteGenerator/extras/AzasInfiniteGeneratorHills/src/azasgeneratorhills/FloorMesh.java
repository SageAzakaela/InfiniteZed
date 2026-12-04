package azasgeneratorhills;
import azasgenerator.World;
import java.nio.FloatBuffer;
import java.util.Arrays;
import org.lwjgl.system.MemoryUtil;

/** Refine geometry once at mesh construction. Cached floor artwork is retained. */
public final class FloorMesh {
    public static boolean enabled(){return World.active()&&World.terrain.amplitude>0;}
    public static int tiles(boolean[] present,int[] rectangles){
        int count=0;
        for(int i=0;i<64;i++)if(present[i]){
            int at=count++*4,x=i%8,y=i/8;
            rectangles[at]=x;rectangles[at+1]=y;rectangles[at+2]=x+1;rectangles[at+3]=y+1;
        }
        return count;
    }
    private static final class Vertices {
        float[] data;int size;
        Vertices(int capacity){data=new float[Math.max(1024,capacity)];}
        void vertexCopy(float value){if(size==data.length)data=Arrays.copyOf(data,data.length*2);data[size++]=value;}
        void vertex(float x,float y,float z,float face){
            if(size+4>data.length)data=Arrays.copyOf(data,Math.max(size+4,data.length*2));
            data[size++]=x;data[size++]=y;data[size++]=z;data[size++]=face;
        }
        void triangle(float cx,float cy,float x,float y,float xx,float yy,float z){vertex(cx,cy,z,0);vertex(x,y,z,0);vertex(xx,yy,z,0);}
        void wall(float[] a,float[] b,float[] c,float[] d,float face){for(float[] p:new float[][]{a,b,c,a,c,d})vertex(p[0],p[1],p[2],face);}
    }
    public static FloatBuffer far(FloatBuffer source){
        if(!enabled()||source==null||source.remaining()%24!=0)return source;
        int start=source.position(),end=source.limit();Vertices out=new Vertices(source.remaining());boolean changed=false;
        for(int i=start;i<end;i+=24){
            float x0=source.get(i),y0=source.get(i+1),z=source.get(i+2),x1=source.get(i+4),y1=source.get(i+9);
            float face=source.get(i+3),span=(float)Math.hypot(x1-x0,source.get(i+5)-y0);
            if(face>=1&&face<=4&&span>1){
                changed=true;int steps=(int)Math.ceil(span);
                for(int j=0;j<steps;j++){float a=j/(float)steps,b=(j+1f)/steps;
                    out.wall(between(source,i,i+4,a),between(source,i,i+4,b),between(source,i+20,i+8,b),between(source,i+20,i+8,a),face);
                }continue;
            }
            // The native far mesher emits axis-aligned top rectangles as six
            // vertices. Other faces and tiny rectangles keep their exact data.
            boolean top=source.get(i+3)==0&&x1>x0&&y1>y0&&source.get(i+5)==y0
                &&source.get(i+8)==x1&&source.get(i+20)==x0&&source.get(i+21)==y1;
            if(!top||x1-x0<=1&&y1-y0<=1){for(int k=0;k<24;k++)out.vertexCopy(source.get(i+k));continue;}
            changed=true;
            for(float y=y0;y<y1;){float yy=Math.min(y1,((float)Math.floor(y/8)+1)*8);
                for(float x=x0;x<x1;){float xx=Math.min(x1,((float)Math.floor(x/8)+1)*8),cx=(x+xx)*.5f,cy=(y+yy)*.5f;
                    edge(out,cx,cy,x,y,xx,y,z,y==y0);edge(out,cx,cy,xx,y,xx,yy,z,xx==x1);
                    edge(out,cx,cy,xx,yy,x,yy,z,yy==y1);edge(out,cx,cy,x,yy,x,y,z,x==x0);x=xx;
                }y=yy;
            }
        }
        if(!changed)return source;
        FloatBuffer refined=MemoryUtil.memAllocFloat(out.size);refined.put(out.data,0,out.size).flip();
        MemoryUtil.memFree(source);return refined;
    }
    private static float[] between(FloatBuffer data,int a,int b,float f){return new float[]{data.get(a)+(data.get(b)-data.get(a))*f,data.get(a+1)+(data.get(b+1)-data.get(a+1))*f,data.get(a+2)+(data.get(b+2)-data.get(a+2))*f};}
    private static void edge(Vertices out,float cx,float cy,float x,float y,float xx,float yy,float z,boolean rim){
        // Unit-spaced perimeter vertices join nearby tile floors and other far
        // rectangles; interiors use eight-tile patches to keep distant meshes small.
        int steps=rim?Math.max(1,(int)Math.ceil(Math.hypot(xx-x,yy-y))):1;
        for(int i=0;i<steps;i++){float a=i/(float)steps,b=(i+1f)/steps;
            out.triangle(cx,cy,x+(xx-x)*a,y+(yy-y)*a,x+(xx-x)*b,y+(yy-y)*b,z);
        }
    }
}
