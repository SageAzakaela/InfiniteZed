-- Purpose-specific original buildings. Shared facilities belong to the neighborhood.
local U=require 'AIGTown/Util'
local H={}
local shops={{'grocery','convenience','laundry','workshop','music','homeoffice'},{'grocery','convenience'},{'laundry','workshop'},{'music','homeoffice'}}
local function divide(size,minimum,maximum)
 local n=math.ceil(size/maximum)
 if math.floor(size/n)<minimum then return nil end
 local out={};for i=1,n do out[i]=math.floor(size/n)+(i<=size%n and 1 or 0) end
 return out
end
function H.plan(W,D,o)
 local front=math.max(5,o.RoomMin);local rear=D-front-2
 local bays=divide(W,2*o.RoomMin+2,2*o.RoomMax+3)
 local rows=rear>0 and divide(rear,o.RoomMin,o.RoomMax)
 if not bays or not rows or not divide(W-5,o.RoomMin,o.RoomMax) then return nil end
 local slots,spines={},{};local x=2
 for _,width in ipairs(bays) do
  local left=math.floor((width-2)/2);local spine=width-2*left;local y=front+4
  spines[#spines+1]=U.rect(x+left,y,spine,rear)
  for _,height in ipairs(rows) do
   slots[#slots+1]=U.rect(x,y,left,height)
   slots[#slots+1]=U.rect(x+left+spine,y,left,height)
   y=y+height
  end
  x=x+width
 end
 return {front=front,slots=slots,spines=spines}
end
function H.layout(b)
 local o,r,W,D=b.o,b.rng,b.width,b.depth
 local p=assert(H.plan(W,D,o),'Separate buildings need room sizes that fit their footprint. Increase minimum width/depth or reduce minimum room size.')
 local roll=r:int(0,99)
 b.purpose=o.purpose or (o.destination and 'civic') or (roll<(o.BusinessLots or 25) and 'business' or roll<(o.BusinessLots or 25)+(o.MixedLots or 10) and 'mixed' or 'home')
 -- A shop-flat needs space for a kitchen, bathroom and bedrooms upstairs.
 if b.purpose=='mixed' and (b.storeys<2 or #p.slots<4) then b.purpose='home' end
 b.family='separate-'..b.purpose
 b.businessRole=o.destination or r:pick(shops[o.ShopMix])
 b.commercial={}
 b.roofAccess=b.flags.Penthouses or b.flags.RoofLounges or b.flags.RoofGardens or b.escape
 b.needsCore=b.storeys>1 or b.roofAccess
 local function room(role,v,z)
  local i=b:room(role,v.x,v.y,v.w,v.h,z)
  if role=='storage' and b.purpose~='home' then b.rooms[i].name='istr_'..b.businessRole end
  if role=='study' then b.rooms[i].name='istr_homeoffice' elseif role=='utility' then b.rooms[i].name='istr_laundry' end
  return i
 end
 for logical=0,b.storeys-1 do
  local z=logical*o.StoreyHeight
  local domestic=b.purpose=='home' or b.purpose=='mixed' and logical>0
  local kitchenLevel=domestic and (logical==0 or b.purpose=='mixed' and logical==1)
  b.commercial[logical]=not domestic or nil
  -- A single front room gives a shop enough sales space and a home a living room.
  local role=domestic and (kitchenLevel and 'livingroom' or 'bedroom') or (logical==0 and b.businessRole or 'homeoffice')
  if role=='bedroom' then
   local widths=assert(divide(W-5,o.RoomMin,o.RoomMax));local x=2
   for _,width in ipairs(widths) do room(role,U.rect(x,2,width,p.front),z);x=x+width end
  else
   local i=room(role,U.rect(2,2,W-5,p.front),z);b.rooms[i].shared=not domestic or nil
  end
  local i=room(b.needsCore and 'stairwell' or domestic and 'kitchen' or b.businessRole,U.rect(W-3,2,5,p.front),z)
  b.rooms[i].shared=not domestic and not b.needsCore or nil
  room('hall',U.rect(2,p.front+2,W,2),z)
  for _,v in ipairs(p.spines) do room('hall',v,z) end
  for i,v in ipairs(p.slots) do
   local kind
   if i==2 then kind='bathroom'
   elseif i==1 and kitchenLevel and b.needsCore then kind='kitchen'
   elseif not domestic then kind='storage'
   elseif i==3 and kitchenLevel and b.needsCore and b.purpose=='home' then kind='utility'
   elseif i==4 and kitchenLevel and b.needsCore and b.purpose=='home' then kind='diningroom'
   elseif i==3 and not kitchenLevel then kind='study'
   elseif i==4 then kind='storage'
   else kind='bedroom' end
   -- Bathrooms remain modest even when the footprint is large; the remainder is storage.
   if kind=='bathroom' and v.h>=5 then
    room(kind,U.rect(v.x,v.y,v.w,3),z)
    room('storage',U.rect(v.x,v.y+3,v.w,v.h-3),z)
   else room(kind,v,z) end
  end
  b.smallCounts[#b.smallCounts+1]=#p.slots
  -- Empty double-height space contains only the necessary intermediate stair landing.
  if b.needsCore and (logical<b.storeys-1 or b.roofAccess) then
   for dz=1,o.StoreyHeight-1 do room('stairwell',U.rect(W-3,2,5,p.front),z+dz) end
  end
  U.pause()
 end
end
function H.roof(b)
 if b.roofAccess then return false end -- Explicit rooftop amenities retain the accessible terrace system.
 b.roofCaps={};b.roofIndoor={};b.terrace={}
 for y=2,b.h-3 do for x=2,b.w-3 do b:add(x,y,b.levels,'roofs_01_22') end end
 if b.needsCore then
  local core;for _,r in ipairs(b.rooms) do if r.z==0 and r.role=='stairwell' then core=r.rects[1];break end end
  for z=0,(b.storeys-1)*b.o.StoreyHeight-1 do b:flight(core.x+1+2*(z%2),core.y+1,z,false) end
 end
 -- Ordinary houses have a roof, not an additional penthouse and entertainment floor.
 if b.purpose=='home' and b.o.Architecture==2 then require('AIGTown/Architecture').gable(b,2,2,b.w-4,b.h-4,b.levels) end
 for z in pairs(b.balconies) do
  for y=0,b.h-1 do for x=0,b.w-1 do if x<2 or y<2 or x>=b.w-2 or y>=b.h-2 then
   b:add(x,y,z,'floors_exterior_tilesandstone_01_8')
   if x==0 or x==b.w-1 then b:add(x,y,z,'fixtures_railings_01_108') end
   if y==0 or y==b.h-1 then b:add(x,y,z,'fixtures_railings_01_109') end
  end end end
 end
 return true
end
return H
