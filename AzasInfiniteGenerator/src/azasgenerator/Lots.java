package azasgenerator;
import java.util.*;

/** Only explicit editor footprints remain. Automatic reconstructed ruins are retired. */
public final class Lots {
    public record Plot(int x,int y,Catalog.Building building,float decay){public boolean inside(int px,int py,int padding){
        if(px<x-padding||py<y-padding||px>x+building.width()+padding||py>y+building.height()+padding)return false;
        if(padding!=0)return true;int xx=px-x,yy=py-y;return xx<building.width()&&yy<building.height()&&building.rooms()[0][yy*building.width()+xx]>0;
    }}
    public record Region(int cx,int cy,List<Plot> plots){}
    public final List<Plot> authored;
    public Lots(Landscape t,Rules r){List<Plot> drawn=new ArrayList<>();for(Design.Mark m:t.design.marks)if(m.kind()=='l')drawn.add(Town.build(m,t));authored=List.copyOf(drawn);}
    // Keep the API for diagnostics and the already-built Hills companion.
    // No setting, including an older saved Lots=true recipe, enables a ruin pool.
    public Region regionAt(int x,int y){return new Region(Math.floorDiv(x,768)*768+384,Math.floorDiv(y,768)*768+384,List.of());}
    public Plot plot(int x,int y,int pad){for(Plot p:authored)if(p.inside(x,y,pad))return p;return null;}
    public boolean road(int x,int y){return false;}
    public float roadDistance(float x,float y){return Float.POSITIVE_INFINITY;}
    void visitRoads(float x,float y,RoadGrading.Visitor visitor){}
    public List<Catalog.Tile> tiles(int x,int y){Plot p=plot(x,y,2);if(p==null)return List.of();return p.building().columns().getOrDefault(Catalog.key(x-p.x(),y-p.y()),List.of());}
}
