package iwtest;
import azasgenerator.Decoration;
import zombie.iso.*;
import zombie.iso.sprite.*;

public final class RuinCheck {
    public static void run(){
        IsoGridSquare square=new IsoGridSquare(null,null,32000,32000,0);
        IsoSprite wallSprite=new IsoSprite();wallSprite.setName("walls_interior_house_01_37");
        IsoObject wall=new IsoObject();wall.sprite=wallSprite;wall.setSquare(square);square.getObjects().add(wall);
        IsoSprite overlay=new IsoSprite();overlay.setName("d_wallcracks_1_21");
        var sprites=IsoSpriteManager.instance.namedMap;IsoSprite previous=sprites.put(overlay.getName(),overlay);
        try{
            Decoration.attach(square,overlay.getName(),wallSprite.getName());Decoration.attach(square,overlay.getName(),wallSprite.getName());
            if(wall.getAttachedAnimSpriteCount()!=1||wall.getAttachedAnimSprite().get(0).parentSprite!=overlay||square.getObjects().size()!=1)
                throw new AssertionError("Wall weathering is detached or duplicated");
            square.getObjects().clear();boolean rejected=false;
            try{Decoration.attach(square,overlay.getName(),wallSprite.getName());}catch(IllegalStateException expected){rejected=true;}
            if(!rejected)throw new AssertionError("Floating wall overlay accepted");
            System.out.println("PASS: cracks attach to actual native wall objects, are idempotent and refuse missing support");
        }finally{if(previous==null)sprites.remove(overlay.getName());else sprites.put(overlay.getName(),previous);}
    }
}
