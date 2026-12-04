package azasgenerator;
import java.util.*;
public final class ContourTest {
    private static void check(boolean b,String why){if(!b)throw new AssertionError(why);}
    private static float maxGrade(ContourPaths.Field f,List<ContourPaths.Point> path){float max=0;for(int i=1;i<path.size();i++)max=Math.max(max,ContourPaths.steepest(f,path.get(i-1),path.get(i)));return max;}
    public static void run(){
        ContourPaths.Field hill=new ContourPaths.Field(){
            public float height(float x,float y){return 16*(float)Math.exp(-(x*x+y*y)/500);}
            public float cost(float x,float y){return 1;}
        };
        var a=new ContourPaths.Point(-61.5f,2.5f);var b=new ContourPaths.Point(61.2f,-1.1f);
        var route=ContourPaths.find(hill,a,b,8,3,.18f,6,64);
        check(!route.isEmpty(),"No contour route around an accessible hill");
        check(route.get(0).equals(a)&&route.get(route.size()-1).equals(b),"Route disconnected from its exact junctions");
        check(route.stream().anyMatch(p->Math.abs(p.y())>20),"Trail still crosses the hill directly");
        check(maxGrade(hill,route)<=.18002,"Smoothing cut across a steep incline");
        check(ContourPaths.find(hill,a,b,8,3,.18f,6,64).equals(route),"Route varies between repeated searches");
        var straight=ContourPaths.find(hill,a,b,8,3,1,0,64);
        var gentle=ContourPaths.find(hill,a,b,8,3,1,12,64);
        check(!straight.isEmpty()&&!gentle.isEmpty()&&maxGrade(hill,gentle)<maxGrade(hill,straight),"Slope preference failed to choose gentler terrain");
        ContourPaths.Field river=new ContourPaths.Field(){public float height(float x,float y){return 0;}public float cost(float x,float y){return Math.abs(x)<2?Float.POSITIVE_INFINITY:1;}};
        check(ContourPaths.find(river,a,b,8,3,.25f,6,64).isEmpty(),"Road bridged an unbroken river");
        ContourPaths.Field cliff=new ContourPaths.Field(){public float height(float x,float y){return x>0?20:0;}public float cost(float x,float y){return 1;}};
        check(ContourPaths.find(cliff,a,b,8,3,.25f,6,64).isEmpty(),"Road climbed an impassable cliff");
        System.out.println("PASS: contour detours, lower-grade preference, hard incline limit after smoothing, exact junctions, deterministic search and bounded river/cliff failures");
    }
}
