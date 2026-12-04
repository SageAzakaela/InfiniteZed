local U=require 'AIGTown/Util'
local B=require 'AIGTown/Bridge'
local D=require 'AIGTown/Building'
local V=require 'AIGTown/Access'
local A=require 'AIGTown/Assets'
U.pause=function()end
local base=B.options(combinedDefaults)
local count,fixtures,privateDoors=0,0,0;local out={}
local business={grocery=true,convenience=true,laundry=true,workshop=true,music=true,homeoffice=true}
for _,purpose in ipairs({'home','business','mixed','civic'}) do
 for _,size in ipairs({{10,12},{12,16},{14,18},{24,32}}) do
 for _,face in ipairs({'N','E','S','W'}) do
 for _,floors in ipairs({1,2,4}) do
  local o=U.copy(base);o.SettlementStyle=2;o.purpose=purpose;o.FloorsMin=floors;o.FloorsMax=floors;o.Additions=0;o.Furniture=200;o.BrokenFurniture=0;o.BurnedBuildings=0
  if purpose=='civic' then o.destination='library' end
  local seed=12121+count*79
  local b=D.new(o,seed,size[1],size[2],face,false)
  assert(not b.accessError,purpose..' '..face..' '..size[1]..'x'..size[2]..' floors '..floors..' seed '..seed..': '..tostring(b.accessError))
  assert(not V.building(b),'Access changed')
  local kitchens,beds,baths=0,0,0
  for i,r in ipairs(b.rooms) do if r.role then
   if r.role=='kitchen' then kitchens=kitchens+1 end
   if r.role=='bedroom' then beds=beds+1 end
   if r.role=='bathroom' then baths=baths+1 end
   if b.purpose=='home' then assert(not business[r.role],'House includes a business') end
   if b.purpose=='business' or b.purpose=='civic' then assert(r.role~='bedroom' and r.role~='kitchen','Business contains a dwelling') end
   if b.purpose=='mixed' and r.z==0 then assert(r.role~='bedroom' and r.role~='kitchen','Shop flat puts domestic rooms in the shop') end
   assert(r.z<b.levels,'Unrequested roof room')
   local expected=({bedroom='bed',bathroom='toilet',kitchen='kitchen-run',livingroom='sofa',utility='laundry-run',study='desk-and-chair',diningroom='dining-set',grocery='checkout',convenience='checkout'})[r.role]
   if expected then
    local found=false;for _,f in ipairs(b.furniture) do if f.room==i and (f.kind==expected or expected=='kitchen-run' and f.kind=='compact-kitchen') then found=true end end
    assert(found,'Missing '..expected..' '..purpose..' '..face..' '..size[1]..'x'..size[2]..' floors '..floors..' room '..i..' seed '..seed);fixtures=fixtures+1
   end
   if r.z<b.levels and r.role~='stairwell' then for _,v in ipairs(r.rects) do for y=v.y,v.y+v.h-1 do for x=v.x,v.x+v.w-1 do assert(b:floorAt(x,y,b.levels),'Missing roof coverage') end end end end
  end end
  if b.purpose=='home' or b.purpose=='mixed' then assert(kitchens==1 and beds>=1 and baths>=1,'Incomplete dwelling or repeated kitchens') end
  assert(#b.stairs==(floors-1)*o.StoreyHeight,'Stairs unnecessarily reach the roof')
  for _,door in ipairs(b.doors) do
   local a=b.owner[U.key(door[1],door[2],door[3])];local c=b.owner[U.key(door[1]-(door[4] and 0 or 1),door[2]-(door[4] and 1 or 0),door[3])]
   if a and c then local ra,rb=b.rooms[a].role,b.rooms[c].role
    assert(not ((ra=='bedroom' or ra=='bathroom') and (rb=='bedroom' or rb=='bathroom')),'Private room used as a corridor');privateDoors=privateDoors+1
   end
  end
  if face=='N' and (floors==1 or floors==2) and size[1]<=14 then out[#out+1]={name=purpose..'-'..size[1]..'-'..floors,family=b.family,purpose=b.purpose,tiles=b.order,rooms=b.rooms,furniture=b.furniture,extras=b.extras,w=b.w,h=b.h,levels=b.levels} end
  count=count+1
 end end end
end
-- Explicit tall ceilings, balconies and rooftop amenities still work.
for _,height in ipairs({1,2,3}) do for _,face in ipairs({'N','E','S','W'}) do
 local o=U.copy(base);o.purpose='home';o.StoreyHeight=height;o.FloorsMin=3;o.FloorsMax=3;o.Balconies=100;o.Penthouses=100;o.RoofLounges=100;o.RoofGardens=100;o.FireEscapes=100;o.Additions=0
 local b=D.new(o,8113+height,12,16,face,false);assert(not b.accessError,tostring(b.accessError));assert(#b.stairs>=3*height,'Missing requested roof access');count=count+1
end end
require 'AzasInfiniteGenerator/Config'
for _,state in ipairs({{terrainRecipe={Seed='old'}},{options={}}}) do assert(AIG.worldRecipe(combinedDefaults,state).Town_SettlementStyle==1) end
local old=AIG.worldRecipe(combinedDefaults,{options={WidthMin=12,WidthMax=18,DepthMin=18,DepthMax=24,FloorsMin=2,FloorsMax=4}})
assert(old.Town_WidthMin==12 and old.Town_DepthMin==18 and old.Town_FloorsMax==4,'Pre-recipe save inherited smaller Sandbox buildings')
REPORT={buildings=count,essentialFixtures=fixtures,privateDoorChecks=privateDoors,oneKitchenPerHome=true,noDomesticRoomsInBusinesses=true,optionalRoofAccess=true,legacyRecipeFallback=true,liveGameplay=false}
EXPORT=out
