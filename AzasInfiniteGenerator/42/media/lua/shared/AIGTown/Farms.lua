local U=require 'AIGTown/Util'
local F={}
local dirt='floors_exterior_natural_01_16'
local crops={'Carrots','Cabbages','Broccoli','Potatoes','Tomato','Corn','Lettuce','Onion'}
local function block(p,x,y,s)
 p:add(x,y,0,s);p.blocked[U.key(x,y)]=true
end
local function path(g,p,x,y,w,h)
 g:pave(p,x,y,w,h,dirt)
end
local function gate(p,x,y,n)
 p:add(x,y,0,'fixtures_doors_fences_01_'..(n and 1 or 0))
 p.gates=p.gates or {};p.gates[U.key(x,y)]=true
end
local function fence(p,x,y,w,h,gx)
 for xx=x,x+w do
  if xx==gx then gate(p,xx,y,true) else block(p,xx,y,'fencing_01_5') end
  block(p,xx,y+h,'fencing_01_5')
 end
 for yy=y,y+h do block(p,x,yy,'fencing_01_4');block(p,x+w,yy,'fencing_01_4') end
end
function F.barn(g,p,x,y,w,h)
 -- A working shed with two usable entrances and storage against its back wall.
 for yy=y,y+h-1 do for xx=x,x+w-1 do
  p:put(xx,yy,0,{'floors_interior_tilesandwood_01_0'});p:add(xx,yy,1,'roofs_01_22');p.blocked[U.key(xx,yy)]=true
 end end
 local doors={x+1,x+w-2}
 for xx=x,x+w-1 do
  local door=xx==doors[1] or xx==doors[2]
  p:add(xx,y,0,'walls_exterior_wooden_02_'..(door and 11 or 1))
  if door then p:add(xx,y,0,'fixtures_doors_01_1') end
  p:add(xx,y+h,0,'walls_exterior_wooden_02_1');p.blocked[U.key(xx,y+h)]=true
 end
 for yy=y,y+h-1 do for _,xx in ipairs({x,x+w}) do p:add(xx,yy,0,'walls_exterior_wooden_02_0');p.blocked[U.key(xx,yy)]=true end end
 p:add(x+w,y+h,0,'walls_exterior_wooden_02_3');p.blocked[U.key(x+w,y+h)]=true
 if g.o.Architecture==2 then require('AIGTown/Architecture').gable(p,x,y,w,h,1) end
 for xx=x+2,x+w-3,2 do if g.o.Furniture>0 then p:add(xx,y+h-1,0,'carpentry_01_16') end end
 p.buildings[#p.buildings+1]={rooms={{name='istr_farmstore',z=0,rects={U.rect(p.x+x,p.y+y,w,h)}},{name='emptyoutside',z=1,rects={U.rect(p.x+x,p.y+y,w,h)}}}}
 for _,dx in ipairs(doors) do p.entries[#p.entries+1]={x=dx,y=y-1} end
 p.accessTargets=p.accessTargets or {};p.accessTargets[#p.accessTargets+1]={x=x+1,y=y+1}
end
function F.build(g,p,v)
 local r,o=g.rng,g.o;local x,y,w,h=v.x,v.y,v.w,v.h
 local varied=o.FarmVariety==2
 local lane=x+math.floor(w*.52);local yard=math.min(varied and 15 or 11,math.floor(h*.35))
 local animal=r:chance(o.AnimalFarms) and w>=28 and h>=30
 v.farm=true;v.farmKind=animal and 'mixed farm' or 'market garden';v.beds={}
 local variant=varied and U.hash(o.Seed,p.x+x,p.y+y,1781)%3 or 0
 if not animal and variant==1 then v.farmKind='grain farm' elseif not animal and variant==2 then v.farmKind='tree nursery' end
 path(g,p,lane,y,2,h);path(g,p,x,y+yard,w,2)
 p.entries[#p.entries+1]={x=lane,y=y}
 -- A broad service yard makes the shed and supplies read as one farmstead.
 local bw=math.min(varied and 18 or 10,math.floor(w*.42)-2);local bh=math.max(4,yard-4)
 F.barn(g,p,x+2,y+3,bw,bh)
 if o.Furniture>0 then
  for i=0,1 do block(p,lane+4+i,y+3,'carpentry_01_16') end
  block(p,lane+4,y+5,'carpentry_02_52')
  if o.Stories>0 then p:extra({'D',lane+4,y+3,0,'farm-harvest','carpentry_01_16',0,''}) end
 end
 local penX=lane+4;local penY=y+yard+4
 local penW=w-(penX-x)-3;local penH=math.min(18,h-yard-7)
 if animal then
  local entry=penX+math.floor(penW/2);fence(p,penX,penY,penW,penH,entry)
  p.entries[#p.entries+1]={x=entry,y=penY-1}
  path(g,p,entry,penY,1,penH)
  block(p,penX+2,penY+2,'location_farm_accesories_01_14')
  block(p,penX+2,penY+4,'location_farm_accesories_01_15')
  -- Spawn in a clear interior pair, away from troughs and the gate.
  p:extra({'F',penX+3,penY+3,penW,penH,r:pick({'istr_chicken','istr_sheep'})})
  p:extra({'T',penX+2,penY+2,'feed'});p:extra({'T',penX+2,penY+4,'water'})
  p.accessTargets=p.accessTargets or {};p.accessTargets[#p.accessTargets+1]={x=entry,y=penY+1}
  -- Low shelters retain an open side into the pasture.
  for xx=penX+1,penX+4 do for yy=penY+penH-3,penY+penH-1 do p:add(xx,yy,1,'roofs_01_22') end end
  for _,xx in ipairs({penX+1,penX+4}) do block(p,xx,penY+penH-2,'fixtures_railings_01_73') end
  for yy=penY,penY+penH do for xx=penX,penX+penW do p.blocked[U.key(xx,yy)]=not (xx==entry and yy==penY) end end
 end
 local beds={{x+2,y+yard+4,lane-x-4,h-yard-7}}
 if not animal then beds[#beds+1]={lane+4,y+yard+4,x+w-3-(lane+4),h-yard-7} end
 local planted=0;local ordinal=0;local cropOffset=r:int(0,#crops-1)
 for areaIndex,area in ipairs(beds) do
  local bx,by,bw2,bh2=area[1],area[2],area[3],area[4]
  for row=0,math.floor((bh2-2)/4) do
   local yy=by+row*4;local kind=crops[(ordinal+cropOffset)%#crops+1];ordinal=ordinal+1
   if v.farmKind=='grain farm' then kind=row%2==0 and 'Barley' or 'Wheat' end
   local inset=varied and math.min(2,math.floor(bw2/5),math.floor(row/3)%3) or 0
   local from,to=bx+inset,bx+bw2-inset-1
   v.beds[#v.beds+1]={x=from,y=yy,w=to-from+1,h=2,crop=kind}
   path(g,p,bx-1,yy-1,bw2+2,1)
   for dy=0,1 do for xx=from,to do
    if g:lawn(p,xx,yy+dy) then
     p:put(xx,yy+dy,0,{dirt})
     if v.farmKind=='tree nursery' and areaIndex==1 then
      if dy==0 and (xx-from)%4==1 and o.Trees>0 then p:add(xx,yy+dy,0,'e_virginiapine_1_1') end
     elseif planted<512 and r:chance(o.FarmDensity or 95) then
      p:add(xx,yy+dy,0,'vegetation_farming_01_1');p:extra({'C',xx,yy+dy,kind});planted=planted+1
     end
     p.blocked[U.key(xx,yy+dy)]=true
    end
   end end
   p.entries[#p.entries+1]={x=bx-1,y=yy-1}
  end
 end
 -- A farm boundary with a usable gate; service access is kept clear.
 local gx=lane
 for xx=x+1,x+w-2 do
  if xx==gx then gate(p,xx,y+1,true)
  elseif xx~=gx+1 then block(p,xx,y+1,'fencing_01_5') end
  if xx~=gx and xx~=gx+1 then block(p,xx,y+h-2,'fencing_01_5') end
 end
 for yy=y+2,y+h-2 do
  if yy~=y+yard and yy~=y+yard+1 then block(p,x+1,yy,'fencing_01_4');block(p,x+w-2,yy,'fencing_01_4') end
 end
 v.cropCount=planted;p.features.workingFarms=(p.features.workingFarms or 0)+1
end
return F
