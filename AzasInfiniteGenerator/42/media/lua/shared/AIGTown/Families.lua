-- Original layouts. Reference research informs room scale, not copied geometry.
local U=require 'AIGTown/Util'
local F={}
local shops={{'grocery','convenience','laundry','workshop','music','homeoffice'},{'grocery','convenience'},{'laundry','workshop'},{'music','homeoffice'}}
local function split(total,minimum,maximum)
 local n=math.ceil(total/maximum)
 if math.floor(total/n)<minimum then return end
 local out={};for i=1,n do out[i]=math.floor(total/n)+(i<=total%n and 1 or 0) end
 return out
end
-- Each row of small rooms opens onto its own cross hall and the side spine.
local function field(x,y,w,h,o)
 local widths=split(w,o.RoomMin,o.RoomMax);if not widths then return end
 local rows=math.max(1,math.ceil((h+2)/(o.RoomMax+2)))
 local available=h-(rows-1)*2
 if math.floor(available/rows)<o.RoomMin or math.ceil(available/rows)>o.RoomMax then return end
 local heights={};for i=1,rows do heights[i]=math.floor(available/rows)+(i<=available%rows and 1 or 0) end
 local slots,halls={},{}
 for j,rh in ipairs(heights) do
  local xx=x;for _,rw in ipairs(widths) do slots[#slots+1]=U.rect(xx,y,rw,rh);xx=xx+rw end
  y=y+rh
  if j<#heights then halls[#halls+1]=U.rect(x,y,w,2);y=y+2 end
 end
 -- Multiple columns need a hall on the first/last boundary as well.
 if #widths>1 then return end
 return slots,halls
end
function F.layout(b)
 local o,r,W,H=b.o,b.rng,b.width,b.depth
 local family=o.family or (r:chance(o.PorchShare or 55) and 'porch' or 'corner-shop')
 local slots,halls,core,kitchen,front,spine,cross,service
 if family=='porch' then
  local kw=math.min(6,W-o.RoomMin-2);local pw=math.min(o.RoomMax,W-kw-2)
  -- Extra width becomes a useful shared dining/library wing, not giant bedrooms.
  kw=W-pw-2
  slots,halls=field(kw+4,12,pw,H-10,o)
  core=U.rect(W-3,2,5,8);front=U.rect(2,5,W-5,5)
  kitchen=U.rect(2,12,kw,H-10);spine=U.rect(kw+2,12,2,H-10);cross=U.rect(2,10,W,2)
 else
  local pw=math.min(o.RoomMax,W-7)
  slots,halls=field(2,H-6,pw,8,o)
  core=U.rect(W-3,H-6,5,8);front=U.rect(2,2,W-5,H-10)
  kitchen=U.rect(W-3,2,5,H-10);spine=U.rect(pw+2,H-6,2,8);cross=U.rect(2,H-8,W,2)
  if W-pw-7>0 then service=U.rect(pw+4,H-6,W-pw-7,8) end
 end
 if not slots or #slots<o.RoomsMin then b.familyFallback='Requested room dimensions/count need the flexible layout';return false end
 b.family=family;b.familyPorch=family=='porch' and U.rect(2,2,W-5,3) or nil
 local order={};for z=0,b.storeys-1 do order[#order+1]=z end
 if o.CommercialPlacement==2 then r:shuffle(order)
 elseif o.CommercialPlacement==3 then order={};for z=0,b.storeys-1,2 do order[#order+1]=z end;for z=1,b.storeys-1,2 do order[#order+1]=z end end
 local n=r:int(o.CommercialMin,o.CommercialMax);if o.LotMix==2 then n=o.CommercialMin elseif o.LotMix==3 then n=o.CommercialMax end
 b.commercial={};for i=1,n do b.commercial[order[i]]=true end;if o.destination then b.commercial[0]=true end
 local function room(role,v,z,shared) local i=b:room(role,v.x,v.y,v.w,v.h,z);b.rooms[i].shared=shared;return i end
 local function publicZone(role,v,z)
  -- Large gathering spaces get distinct connected activity rooms.
  local alongX=v.w>=v.h;local size=alongX and v.w or v.h;local count=math.max(1,math.ceil(size/12));local at=0
  for i=1,count do local span=math.floor(size/count)+(i<=size%count and 1 or 0)
   local kind=i==1 and role or (i%2==0 and 'livingroom' or 'library')
   room(kind,U.rect(v.x+(alongX and at or 0),v.y+(alongX and 0 or at),alongX and span or v.w,alongX and v.h or span),z,kind~='kitchen');at=at+span
  end
 end
 for logical=0,b.storeys-1 do local z=logical*o.StoreyHeight
  room('stairwell',core,z)
  local role=b.commercial[logical] and (o.preferredShop or r:pick(shops[o.ShopMix])) or 'livingroom'
  if logical==0 and o.destination then role=o.destination end
  publicZone(role,front,z);publicZone('kitchen',kitchen,z)
  if service then publicZone('library',service,z) end
  room('hall',spine,z);room('hall',cross,z)
  for _,v in ipairs(halls) do room('hall',v,z) end
  local count=r:int(o.RoomsMin,math.min(o.RoomsMax,#slots));b.smallCounts[#b.smallCounts+1]=count
  for i,v in ipairs(slots) do
   local kind=i==1 and 'bathroom' or 'bedroom'
   if i>count then kind='livingroom'
   elseif i>2 then local chance=r:int(0,99);kind=chance<o.Bedrooms and 'bedroom' or chance<o.Bedrooms+o.Bathrooms and 'bathroom' or 'homeoffice' end
   if o.Bedrooms==0 and kind=='bedroom' then kind='homeoffice' end
   if o.Bathrooms==0 and kind=='bathroom' then kind='homeoffice' end
   room(kind,v,z,i>count or nil)
  end
  for dz=1,o.StoreyHeight-1 do room('stairwell',core,z+dz) end
  U.pause()
 end
 return true
end
function F.side(e,f)
 return f=='N' and e.n and e.a and not e.b or f=='S' and e.n and e.b and not e.a or f=='W' and not e.n and e.a and not e.b or f=='E' and not e.n and e.b and not e.a
end
function F.deck(b)
 local v=b.familyPorch;if not v then return end
 for z=0,b.levels do if z==0 or b.balconies[z] then
  for y=v.y,v.y+v.h-1 do for x=v.x,v.x+v.w-1 do local xx,yy=b:transform(x,y);b:add(xx,yy,z,'floors_exterior_tilesandstone_01_8') end end
 end end
end
return F
