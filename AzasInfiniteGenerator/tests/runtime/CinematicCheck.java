package iwtest;
import java.lang.reflect.*;
import java.util.*;
import azasgenerator.*;
import azasgeneratorhills.HeightAtlas;
import viewpoint.core.Frame;

public final class CinematicCheck {
    static void check(boolean ok,String why){if(!ok)throw new AssertionError(why);}
    public static void run(Frame frame,Object drawer,Method look,float[] eye,float[] dir,
            Map<Object,Object> frames,Constructor<?> renderShot,Class<?> shotType)throws Exception {
        Terrain saved=World.terrain;
        World.terrain=new Terrain("level hill",640,.3f,12,128,1024,4,0,0,false){@Override public float height(float x,float y){return 8;}};
        HeightAtlas.usePrepared(HeightAtlas.build(World.terrain,33024,33024,null,()->false));
        Object shot=shotType.getDeclaredConstructors()[0].newInstance(32995.0,33000.0,3.5,33000.0,33000.0,.9,0.0);
        frames.put(frame,renderShot.newInstance(shot,55.0,10L));
        // The player can move within a fixed/tracking dead zone without moving
        // the shot target. Flat raised terrain must be a pure translation.
        for(int i=0;i<=240;i++){
            frame.camX=33000+i/48f;frame.camY=33000;
            check(viewpoint.input.FreeCam.view(frame,0,1.6f,0,eye,dir),"Director camera absent");
            float dy=dir[1];look.invoke(drawer);
            check(Math.abs(eye[1]-11.5f)<.002,"False terrain crane: camera height="+eye[1]+", expected 11.5 at player step "+i);
            check(Math.abs(dir[1]-dy)<.0001,"Flat terrain changed the cinematic pitch");
            float before=eye[1];look.invoke(drawer);check(eye[1]==before,"Repeated view pass accumulated hill lift");
        }
        // Independent intermediate hand/third-person view, not the stored shot.
        eye[0]=eye[2]=0;eye[1]=1.6f;dir[0]=dir[1]=0;dir[2]=-1;
        look.invoke(drawer);check(Math.abs(eye[1]-9.6f)<.001&&dir[1]==0,"Director target leaked into the hand view");
        // A cut is applied at the new shot immediately, without old-shot carryover.
        shot=shotType.getDeclaredConstructors()[0].newInstance(33012.0,33004.0,2.0,33005.0,33000.0,1.0,0.0);
        frames.put(frame,renderShot.newInstance(shot,55.0,11L));
        check(viewpoint.input.FreeCam.view(frame,0,1.6f,0,eye,dir),"Director camera absent after cut");
        look.invoke(drawer);check(Math.abs(eye[1]-10)<.001,"Previous shot carried elevation across a cut");
        frames.clear();World.terrain=saved;HeightAtlas.usePrepared(HeightAtlas.build(saved,33024,33024,null,()->false));
        System.out.println("PASS: held cinematic shot stays at one height as player walks through its dead zone on a level hill");
        walk(frame,drawer,look,eye,dir,frames,renderShot,shotType);
        World.terrain=saved;frames.clear();
    }
    static Object copyRecord(Object source,String name,Object value)throws Exception {
        RecordComponent[] fields=source.getClass().getRecordComponents();Class<?>[] types=new Class<?>[fields.length];Object[] values=new Object[fields.length];
        for(int i=0;i<fields.length;i++){types[i]=fields[i].getType();values[i]=fields[i].getName().equals(name)?value:fields[i].getAccessor().invoke(source);}
        return source.getClass().getDeclaredConstructor(types).newInstance(values);
    }
    static double number(Object value,String method)throws Exception{return ((Number)value.getClass().getMethod(method).invoke(value)).doubleValue();}
    static void walk(Frame frame,Object drawer,Method look,float[] eye,float[] dir,Map<Object,Object> frames,
            Constructor<?> renderShot,Class<?> shotType)throws Exception {
        Class<?> directorType=Class.forName("azakaela.directorscut.Director"),subjectType=Class.forName("azakaela.directorscut.Director$Subject"),
            settingsType=Class.forName("azakaela.directorscut.Settings"),trackingType=Class.forName("azakaela.directorscut.TrackingSettings"),worldType=Class.forName("azakaela.directorscut.Director$World");
        Object settings=copyRecord(settingsType.getMethod("defaults").invoke(null),"smooth",true);
        Object openWorld=Proxy.newProxyInstance(worldType.getClassLoader(),new Class<?>[]{worldType},(p,m,a)->true);
        Method update=directorType.getMethod("update",subjectType,settingsType,trackingType,worldType,double.class,boolean.class,boolean.class);
        Constructor<?> subject=subjectType.getConstructor(double.class,double.class,double.class,double.class,double.class,double.class,boolean.class);
        World.terrain=new Landscape("12345",new Rules("Hills=64\nHillScale=128\nHillContrast=2.3\nHillRoughness=.25\nTowns=false\nLots=false\nRoadEarthworks=true"));
        HeightAtlas.usePrepared(HeightAtlas.build(World.terrain,33024,33024,null,()->false));
        double maxStep=0,maxExtra=0;int samples=0,cuts=0;
        for(int mode:new int[]{2,3}){
            Object director=directorType.getConstructor().newInstance(),tracking=copyRecord(trackingType.getMethod("defaults").invoke(null),"mode",mode);
            double lastX=0,lastY=0,lastHeight=0,lastBase=0;long previous=-1;
            for(int i=0;i<5400;i++){
                double x=33000+i*.025,y=33000+Math.sin(i*.003)*4;
                Object person=subject.newInstance(x,y,0.0,Math.atan2(Math.cos(i*.003)*.012,.025),1.0,16.0/9,false);
                Object result=update.invoke(director,person,settings,tracking,openWorld,1.0/60,i>0&&i%1800==0,true);
                Object shot=result.getClass().getMethod("shot").invoke(result);
                if(shot==null)continue;
                long epoch=((Number)result.getClass().getMethod("number").invoke(result)).longValue();
                frame.camX=(float)x;frame.camY=(float)y;frame.number++;
                frames.put(frame,renderShot.newInstance(shot,55.0,epoch));
                check(viewpoint.input.FreeCam.view(frame,0,1.6f,0,eye,dir),"Tracking provider unavailable");
                float raw=eye[1],cx=frame.camX-eye[0],cy=frame.camY-eye[2];
                float terrain=HeightAtlas.height(cx,cy);look.invoke(drawer);
                check(azasgeneratorhills.Heights.active()&&terrain>0,"Tracking fixture is not exercising active hills");
                double extra=eye[1]-raw-terrain;maxExtra=Math.max(maxExtra,extra);
                check(extra>=-.001&&extra<=2.001,"Unbounded tracking terrain clearance: "+extra);
                double tx=number(shot,"tx"),ty=number(shot,"ty"),th=number(shot,"th")+HeightAtlas.height((float)tx,(float)ty);
                double dx=cx-tx,dz=cy-ty,dy=th-eye[1],length=Math.sqrt(dx*dx+dy*dy+dz*dz);
                check((dx*dir[0]+dy*dir[1]+dz*dir[2])/length>.99999,"Lost actual cinematic target during tracking/transition");
                if(epoch==previous&&Math.hypot(cx-lastX,cy-lastY)<.2&&Math.abs(raw-lastBase)<.1){
                    maxStep=Math.max(maxStep,Math.abs(eye[1]-lastHeight));
                    check(Math.abs(eye[1]-lastHeight)<.18,"Vertical snap during an otherwise smooth tracking shot");
                }
                if(epoch!=previous)cuts++;
                previous=epoch;lastX=cx;lastY=cy;lastHeight=eye[1];lastBase=raw;samples++;
                if(i%120==0){float before=eye[1];look.invoke(drawer);check(before==eye[1],"Tracking multi-pass accumulation");}
            }
        }
        // Optional integration must still yield to Viewpoint free camera.
        viewpoint.input.FreeCam.active=true;eye[0]=3;eye[1]=1.6f;eye[2]=2;dir[0]=0;dir[1]=.2f;dir[2]=-.98f;
        float beforePitch=dir[1];look.invoke(drawer);check(dir[1]==beforePitch,"Free-camera pitch overridden");viewpoint.input.FreeCam.active=false;
        System.out.println("PASS: "+samples+" frames of native manual/automatic tracking, "+cuts+" shots/cuts, maximum smooth-frame height step="+maxStep+", extra clearance="+maxExtra);
    }
}
