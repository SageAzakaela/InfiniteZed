package azasgenerator;

import zombie.buildingRooms.*;
import zombie.characters.IsoPlayer;
import zombie.inventory.*;
import zombie.iso.*;
import java.util.*;

/** Main-thread finish only after every generated column of a nearby lot is loaded.
 * One building and at most four containers per call; never a global room refresh.
 */
public final class BuildingFinish {
    private static final String DONE="AIGBuildingFinished",ROOMS="AIGBuildingRooms";
    public static void step(IsoPlayer player){
        if(player==null||!World.active()||!(World.terrain instanceof Landscape t))return;
        IsoCell cell=IsoWorld.instance.getCell();if(cell==null)return;Set<Lots.Region> regions=new HashSet<>();
        int px=(int)player.getX(),py=(int)player.getY();
        for(int dx:new int[]{-56,0,56})for(int dy:new int[]{-56,0,56})regions.add(t.lots.regionAt(px+dx,py+dy));
        List<Lots.Plot> nearby=new ArrayList<>(t.lots.authored);for(var region:regions)nearby.addAll(region.plots());
        for(var p:nearby){
            var b=p.building();if(Math.abs(p.x()+b.width()/2-px)>56||Math.abs(p.y()+b.height()/2-py)>56)continue;
            IsoGridSquare anchor=cell.getGridSquare(p.x(),p.y(),0);
            if(anchor==null||anchor.getModData().rawget(DONE)!=null)continue;
            boolean ready=true;
            for(int y=0;y<=b.height()&&ready;y++)for(int x=0;x<=b.width();x++){
                IsoGridSquare sq=cell.getGridSquare(p.x()+x,p.y()+y,0);
                if(sq==null||sq.getModData().rawget("AIGGenerated2")==null){ready=false;break;}
            }
            if(!ready)continue;
            try {
                if(anchor.getModData().rawget(ROOMS)==null){register(p);anchor.getModData().rawset(ROOMS,Boolean.TRUE);return;}
                int filled=0;
                for(int z=0;z<b.rooms().length;z++)for(int y=0;y<=b.height();y++)for(int x=0;x<=b.width();x++){
                    IsoGridSquare sq=cell.getGridSquare(p.x()+x,p.y()+y,z);if(sq==null)continue;
                    for(int i=0;i<sq.getObjects().size();i++){IsoObject object=sq.getObjects().get(i);for(int c=0;c<object.getContainerCount();c++){
                        ItemContainer container=object.getContainerByIndex(c);if(container==null||container.isExplored())continue;
                        // Persist before rolling: save/reload or a failed distribution cannot duplicate loot.
                        container.setExplored(true);ItemPickerJava.fillContainer(container,player);
                        if(++filled>=4)return;
                    }}
                }
                anchor.getModData().rawset(DONE,Boolean.TRUE);
            }catch(Exception error){
                // Stop retrying a broken lot every second. Keep all already-generated scenery.
                anchor.getModData().rawset(DONE,"error");System.err.println("[Aza Infinite World] Building finish failed at "+p.x()+","+p.y()+": "+error);
            }
            return;
        }
    }
    static void register(Lots.Plot p){
        var b=p.building();IsoMetaGrid meta=IsoWorld.instance.getMetaGrid();
        boolean existing=false,missing=false;
        for(int z=0;z<b.rooms().length;z++)for(int n=0;n<b.rooms()[z].length;n++)if(b.rooms()[z][n]>0){
            RoomDef old=meta.getRoomAt(p.x()+n%b.width(),p.y()+n/b.width(),z);
            if(old==null)missing=true;
            else {existing=true;if(!old.getName().equals(b.roomNames().get(b.rooms()[z][n]-1)))throw new IllegalStateException("Unrelated room metadata overlaps lot");}
        }
        if(existing&&!missing)return;
        if(existing)throw new IllegalStateException("Partial room metadata; leaving existing rooms intact");
        BREBuilding building=new BuildingRoomsEditor().createBuilding();
        for(int z=0;z<b.rooms().length;z++)for(int id=1;id<=b.roomNames().size();id++){
            BRERoom room=null;int[] mask=b.rooms()[z];
            for(int y=0;y<b.height();y++)for(int x=0;x<b.width();){
                if(mask[y*b.width()+x]!=id){x++;continue;}
                int start=x;while(x<b.width()&&mask[y*b.width()+x]==id)x++;
                if(room==null){room=building.createRoom(z);room.setName(b.roomNames().get(id-1));}
                room.addRectangle(p.x()+start,p.y()+y,x-start,1);
            }
        }
        if(!building.isValid())throw new IllegalStateException("Engine rejected building rooms");
        building.applyChanges(true);
        Set<RoomDef> refreshed=new HashSet<>();
        for(int z=0;z<b.rooms().length;z++)for(int n=0;n<b.rooms()[z].length;n++)if(b.rooms()[z][n]>0){
            RoomDef room=meta.getRoomAt(p.x()+n%b.width(),p.y()+n/b.width(),z);
            if(room==null)throw new IllegalStateException("Room registration missing");
            if(refreshed.add(room)){room.getBuilding().setUserDefined(false);room.setExplored(true);room.refreshSquares();}
        }
    }
}
