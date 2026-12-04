package azasgenerator;
import java.util.*;

/** Bounded deterministic search over the same height field used by the renderer. */
public final class ContourPaths {
    public interface Field {float height(float x,float y);float cost(float x,float y);}
    public record Point(float x,float y){}
    private record Node(int x,int y,float cost,float estimate,Node parent){}
    private static long key(int x,int y){return ((long)x<<32)^(y&0xffffffffL);}
    public static float steepest(Field field,Point a,Point b){
        float length=(float)Math.hypot(b.x-a.x,b.y-a.y);if(length<.001f)return 0;
        int steps=Math.max(1,(int)Math.ceil(length/2));float previous=field.height(a.x,a.y),peak=0;
        for(int i=1;i<=steps;i++){float f=i/(float)steps,h=field.height(a.x+(b.x-a.x)*f,a.y+(b.y-a.y)*f);peak=Math.max(peak,Math.abs(h-previous)/(length/steps));previous=h;}
        return peak;
    }
    private static float edge(Field field,Point a,Point b,float limit,float penalty,int grid){
        float length=(float)Math.hypot(b.x-a.x,b.y-a.y);if(length<.001f)return 0;
        int steps=Math.max(1,(int)Math.ceil(length/2));float previous=field.height(a.x,a.y),sum=0;
        if(!Float.isFinite(field.cost(a.x,a.y)))return Float.POSITIVE_INFINITY;
        for(int i=1;i<=steps;i++){
            float f=i/(float)steps,x=a.x+(b.x-a.x)*f,y=a.y+(b.y-a.y)*f;
            float cost=field.cost(x,y);if(!Float.isFinite(cost))return Float.POSITIVE_INFINITY;
            float h=field.height(x,y),grade=Math.abs(h-previous)/(length/steps);previous=h;
            if(grade>limit+.00001f)return Float.POSITIVE_INFINITY;
            float ratio=grade/limit;sum+=cost+penalty*ratio*ratio;
        }
        return length/grid*sum/steps;
    }
    private static Point point(int x,int y,int sx,int sy,int tx,int ty,Point a,Point b,int grid){
        return x==sx&&y==sy?a:x==tx&&y==ty?b:new Point(x*grid,y*grid);
    }
    public static List<Point> find(Field field,Point a,Point b,int grid,int mode,float limit,float penalty,float margin){
        int sx=Math.round(a.x/grid),sy=Math.round(a.y/grid),tx=Math.round(b.x/grid),ty=Math.round(b.y/grid);
        if(sx==tx&&sy==ty)return Float.isFinite(edge(field,a,b,limit,penalty,grid))?List.of(a,b):List.of();
        PriorityQueue<Node> open=new PriorityQueue<>(Comparator.comparingDouble(Node::estimate).thenComparingInt(Node::x).thenComparingInt(Node::y));
        Map<Long,Float> best=new HashMap<>();open.add(new Node(sx,sy,0,0,null));best.put(key(sx,sy),0f);Node end=null;
        float minX=Math.min(a.x,b.x)-margin,maxX=Math.max(a.x,b.x)+margin,minY=Math.min(a.y,b.y)-margin,maxY=Math.max(a.y,b.y)+margin;
        for(int budget=0;!open.isEmpty()&&budget<768;budget++){
            Node n=open.poll();if(n.cost>best.getOrDefault(key(n.x,n.y),Float.MAX_VALUE))continue;
            if(n.x==tx&&n.y==ty){end=n;break;}
            Point from=point(n.x,n.y,sx,sy,tx,ty,a,b,grid);
            for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
                if(dx==0&&dy==0||mode==1&&dx!=0&&dy!=0)continue;
                int x=n.x+dx,y=n.y+dy;Point to=point(x,y,sx,sy,tx,ty,a,b,grid);
                if(to.x<minX||to.x>maxX||to.y<minY||to.y>maxY)continue;
                float cost=n.cost+edge(field,from,to,limit,penalty,grid);long k=key(x,y);
                if(!Float.isFinite(cost)||cost>=best.getOrDefault(k,Float.MAX_VALUE))continue;
                best.put(k,cost);
                // Slightly weighted search keeps large streaming networks bounded.
                open.add(new Node(x,y,cost,cost+1.2f*(float)Math.hypot(b.x-to.x,b.y-to.y)/grid,n));
            }
        }
        if(end==null)return List.of();
        List<Point> path=new ArrayList<>();for(Node n=end;n!=null;n=n.parent)path.add(point(n.x,n.y,sx,sy,tx,ty,a,b,grid));Collections.reverse(path);
        if(mode!=3)return path;
        // Smooth free-angle trails only when the shortcut is also safe and does
        // not undo the lower-gradient route by cutting straight across a hill.
        List<Point> smooth=new ArrayList<>();int at=0;smooth.add(path.get(0));
        while(at<path.size()-1){int next=at+1;float original=0;
            for(int j=at+1;j<path.size()&&j<=at+6;j++){
                original+=edge(field,path.get(j-1),path.get(j),limit,penalty,grid);
                if(edge(field,path.get(at),path.get(j),limit,penalty,grid)<=original*1.03f)next=j;
            }
            smooth.add(path.get(next));at=next;
        }
        return smooth;
    }
}
