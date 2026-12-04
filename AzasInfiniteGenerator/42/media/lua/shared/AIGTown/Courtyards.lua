local U=require 'AIGTown/Util'
local D=require 'AIGTown/Building'
local N=require 'AIGTown/Neighborhood'
local Q={}
function Q.build(g,p,v,seed)
 if g.o.SettlementStyle==2 or g.o.FamilyLayouts==2 then return Q.cluster(g,p,v,seed) end
 local o=g.o;local width=math.min(o.WidthMax,math.max(o.WidthMin,12));local depth=math.min(o.DepthMax,math.max(o.DepthMin,18))
 local wingW,wingH=width+4,depth+4
 if v.w<wingW*2+11 or v.h<wingH+12 then return false end
 local a=N.forBuilding(o,U.hash(seed,1,0,1621));local b=N.forBuilding(o,U.hash(seed,2,0,1621))
 -- Step the roofs within the requested range. Each wing retains its own core.
 a.FloorsMax=a.FloorsMin;b.FloorsMin=math.min(b.FloorsMax,b.FloorsMin+1)
 a.CommercialMax=math.min(a.CommercialMax,a.FloorsMin);a.CommercialMin=math.min(a.CommercialMin,a.CommercialMax)
 local left,right=v.x+2,v.x+v.w-wingW-2;local y=v.y+2
 p:stamp(D.new(a,U.hash(seed,1,0,1623),width,depth,'N',false),left,y)
 p:stamp(D.new(b,U.hash(seed,2,0,1623),width,depth,'N',false),right,y)
 local gx=v.x+math.floor(v.w/2)-2;local gy=y+math.floor(wingH/2)-2
 g:gazebo(p,gx,gy)
 local shape='paired courtyard'
 -- A third private wing closes a U around the shared outdoor room.
 if v.h>=wingH+24 and o.RoomsMin<=2 then
  local c=N.forBuilding(o,U.hash(seed,3,0,1621))
  p:stamp(D.new(c,U.hash(seed,3,0,1623),7,5,'N',true),gx-3,y+wingH+7)
  shape='U courtyard'
 end
 g:pave(p,gx+1,v.y,2,v.h,g.walk)
 p.entries[#p.entries+1]={x=gx+1,y=v.y}
 v.court=true;v.courtKind=shape
 p.features.courtyards=(p.features.courtyards or 0)+1
 return true
end
function Q.cluster(g,p,v,seed)
 local o=g.o;local width=o.WidthMin;local depth=o.DepthMin
 local ww,hh=depth+4,width+4;local gap=11
 if v.w<2*ww+gap+4 or v.h<hh+8 then return false end
 local homes={}
 for i,face in ipairs({'E','W'}) do
  local settings=N.forBuilding(o,U.hash(seed,i,0,1621));settings.family='porch';if o.SettlementStyle==2 then settings.purpose='home' end
  local b=D.new(settings,U.hash(seed,i,0,1623),width,depth,face,false)
  if b.accessError then return false end
  homes[#homes+1]={b=b,x=i==1 and v.x+2 or v.x+v.w-ww-2,y=v.y+3}
 end
 local gx=v.x+math.floor(v.w/2)-2;local gy=v.y+math.floor(hh/2)+1
 -- A third wing is a complete independently accessible home, facing the court.
 if v.h>=hh+depth+16 and v.w>=width+8 then
  local settings=N.forBuilding(o,U.hash(seed,3,0,1621));settings.family='porch';if o.SettlementStyle==2 then settings.purpose='home' end
  local b=D.new(settings,U.hash(seed,3,0,1623),width,depth,'N',false)
  if not b.accessError then homes[#homes+1]={b=b,x=v.x+math.floor((v.w-b.w)/2),y=v.y+hh+10} end
 end
 for _,h in ipairs(homes) do p:stamp(h.b,h.x,h.y) end
 g:gazebo(p,gx,gy)
 -- A clear two-tile route beside the pavilion, never through its table.
 g:pave(p,gx-3,v.y,2,v.h,g.walk)
 p.entries[#p.entries+1]={x=gx-3,y=v.y}
 v.court=true;v.courtKind='inward garden cluster'
 p.features.courtyards=(p.features.courtyards or 0)+1
 p.features.courtyardHomes=(p.features.courtyardHomes or 0)+#homes
 return true
end
return Q
