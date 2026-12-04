package azasgenerator;
import zombie.iso.*;
import zombie.iso.sprite.*;
import java.util.*;

/** Runs only in native generation of previously empty squares, never a tick repaint. */
public final class Decoration {
    private static final String MARKER="AIGGenerated2";
    public static void apply(IsoCell cell,IsoChunk chunk,IsoGridSquare square,int x,int y,int z){
        if(z!=0||!World.active()||!(World.terrain instanceof Landscape t)||square.getModData().rawget(MARKER)!=null)return;
        if(t.commons.town(x,y)){String floor=t.floorSprite(x,y);if(floor!=null)setFloor(cell,square,floor,x,y,0);square.getModData().rawset(MARKER,Boolean.TRUE);square.RecalcProperties();return;}
        List<Catalog.Tile> tiles=new ArrayList<>(t.lots.tiles(x,y));tiles.addAll(t.design.barriers(x,y));
        // Validate all sprites before creating any part of this column. Never use
        // WorldGenTile.applyTile's native carpentry fallback for missing sprites.
        for(var tile:tiles)if(sprite(tile.sprite())==null)throw new IllegalStateException("Verified building tile unavailable: "+tile.sprite());
        String ground=t.floorSprite(x,y);if(ground!=null)setFloor(cell,square,ground,x,y,0);
        for(var tile:tiles){IsoGridSquare dest=square;
            if(tile.z()!=0){dest=chunk.getGridSquare(Math.floorMod(x,8),Math.floorMod(y,8),tile.z());if(dest==null){dest=IsoGridSquare.getNew(cell,null,x,y,tile.z());chunk.setSquare(Math.floorMod(x,8),Math.floorMod(y,8),tile.z(),dest);}}
            if(tile.kind().startsWith("attach:"))attach(dest,tile.sprite(),tile.kind().substring(7));
            else if(tile.kind().equals("floor")||tile.kind().equals("roof"))setFloor(cell,dest,tile.sprite(),x,y,tile.z());else add(cell,dest,tile.sprite(),x,y,tile.z());
            dest.RecalcProperties();
        }
        for(String detail:t.details.at(x,y))add(cell,square,detail,x,y,0);
        TreeGrowth.mark(square);
        square.getModData().rawset(MARKER,Boolean.TRUE);square.RecalcProperties();
    }
    private static IsoSprite sprite(String name){IsoSprite s=IsoSpriteManager.instance.namedMap.get(name);return s!=null&&name.equals(s.getName())?s:null;}
    public static void attach(IsoGridSquare square,String overlay,String target){
        // PZArrayList intentionally does not implement an iterator.
        for(int i=0;i<square.getObjects().size();i++){IsoObject object=square.getObjects().get(i);if(object.getSprite()!=null&&target.equals(object.getSprite().getName())){
            IsoSprite art=sprite(overlay);if(art==null)throw new IllegalStateException("Vanilla ruin overlay unavailable: "+overlay);
            if(!object.isAttachedAnimSprite(art))object.addAttachedAnimSprite(art);return;
        }}
        throw new IllegalStateException("Ruin overlay has no supporting wall: "+target);
    }
    private static void add(IsoCell cell,IsoGridSquare square,String name,int x,int y,int z){IsoSprite s=sprite(name);if(s==null)throw new IllegalStateException("Vanilla tile unavailable: "+name);CellLoader.DoTileObjectCreation(s,s.getType(),square,cell,x,y,z,name);}
    private static void setFloor(IsoCell cell,IsoGridSquare square,String name,int x,int y,int z){IsoSprite s=sprite(name);if(s==null)throw new IllegalStateException("Vanilla floor unavailable: "+name);IsoObject floor=square.getFloor();if(floor!=null)floor.setSprite(s);else add(cell,square,name,x,y,z);}
}
