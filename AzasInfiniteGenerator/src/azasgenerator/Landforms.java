package azasgenerator;

/** Continuous regional landforms. An erosion-inspired shape, not a drainage simulation.
 * Keep arithmetic matched by aigLandform in the optional hills shader. */
public final class Landforms {
    private static float corner(Terrain t,int x,int y,float dx,float dy,int salt){
        float a=.5f-dx*dx-dy*dy;if(a<=0)return 0;
        int h=Terrain.mix(x*0x1f123bb5 ^ y*0x5f356495 ^ t.hash ^ salt)&7;
        float g=switch(h){case 0->dx+dy;case 1->-dx+dy;case 2->dx-dy;case 3->-dx-dy;case 4->dx;case 5->-dx;case 6->dy;default->-dy;};
        a*=a;return a*a*g;
    }
    static float noise(Terrain t,float x,float y,int salt){
        float skew=(x+y)*.3660254f;int ix=(int)Math.floor(x+skew),iy=(int)Math.floor(y+skew);
        float unskew=(ix+iy)*.21132487f,dx=x-(ix-unskew),dy=y-(iy-unskew);
        int sx=dx>dy?1:0,sy=1-sx;
        return 70*(corner(t,ix,iy,dx,dy,salt)+corner(t,ix+sx,iy+sy,dx-sx+.21132487f,dy-sy+.21132487f,salt)+corner(t,ix+1,iy+1,dx-1+.42264974f,dy-1+.42264974f,salt));
    }
    public static float height(Landscape t,float x,float y){
        float px=(x-Terrain.SPAWN)/t.hillScale,py=(y-Terrain.SPAWN)/t.hillScale;
        float u=px*.8f+py*.6f,v=py*.8f-px*.6f;
        float wx=noise(t,u*.18f,v*.18f,6101),wy=noise(t,u*.18f+19,v*.18f-31,6103);
        u+=wx*.85f*t.hillMeander;v+=wy*.85f*t.hillMeander;
        float region=noise(t,u*.16f,v*.16f,6113),upland=Terrain.smooth(-.4f,.5f,region);
        float ridged=noise(t,u*.6f,v*.35f,6121);
        float ridge=1-(float)Math.sqrt(ridged*ridged+.025f);
        float channel=Math.abs(noise(t,u*.22f+7,v*.22f-13,6131));
        float valley=1-Terrain.smooth(.06f,.5f,channel);
        float field=.5f+region*.24f+noise(t,u*.46f,v*.46f,6117)*.12f;
        field+=(ridge-.5f)*.28f*t.hillRidges*(.35f+.65f*upland);
        field-=.22f*t.hillValleys*valley;
        field+=noise(t,u*1.4f,v*1.4f,6143)*(.05f+.08f*t.roughness)*(1-.9f*valley)*(.3f+.7f*upland);
        // Soft contrast avoids the clipped plateaus of the original field.
        float delta=(field-.5f)*t.contrast;
        return .5f+delta/(1+2*Math.abs(delta));
    }
    private Landforms(){}
}
