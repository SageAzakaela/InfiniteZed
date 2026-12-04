local U=require 'AIGTown/Util'
local B=require 'AIGTown/Bridge'
local D=require 'AIGTown/Building'
local P=require 'AIGTown/Plan'
local V=require 'AIGTown/Access'
local G=require 'AIGTown/Planner'
local A=require 'AIGTown/Assets'
U.pause=function()end
local base=B.options(combinedDefaults);base.SettlementStyle=1
local function options(extra)local o=U.copy(base);for k,v in pairs(extra or {})do o[k]=v end;return o end
local exported={};local count=0;local privacy=0;local essential=0
for _,family in ipairs({'porch','corner-shop'}) do
 for _,size in ipairs({{12,18},{16,24},{24,32},{36,40}})do
 for _,face in ipairs({'N','E','S','W'})do
 for _,floors in ipairs({2,3,6})do
  local o=options{FamilyLayouts=2,family=family,FloorsMin=floors,FloorsMax=floors,RoomsMin=2,RoomsMax=8,RoomMin=3,RoomMax=6,Furniture=200,Decoration=180,Stories=100,BurnedBuildings=0,BrokenFurniture=0,Additions=0,Balconies=100,FireEscapes=100,Penthouses=50}
  local b=D.new(o,1931+count*71,size[1],size[2],face,false)
  assert(b.family==family,'Family silently fell back');assert(not b.accessError,family..' '..face..' '..size[1]..'x'..size[2]..' '..floors..': '..tostring(b.accessError))
  assert(not V.building(b),'Access changed after construction')
  for _,f in ipairs(b.furniture)do if f.kind=='display-aisle' then for _,q in ipairs(f.items)do
   local props=A.props[q[4]];assert(props.solid and props.IsMoveAble and props.container=='shelves' and not props.SpriteGridPos,'Aisle contains an unsupported wall shelf or incomplete assembly')
  end end end
  for _,door in ipairs(b.doors)do
   local a=b.owner[U.key(door[1],door[2],door[3])];local c=b.owner[U.key(door[1]-(door[4] and 0 or 1),door[2]-(door[4] and 1 or 0),door[3])]
   if a and c then
    local ra,rb=b.rooms[a].role,b.rooms[c].role
    assert(not ((ra=='bedroom' or ra=='bathroom') and (rb=='bedroom' or rb=='bathroom')),'Private room used as a corridor');privacy=privacy+1
   end
  end
  for i,r in ipairs(b.rooms)do if r.role then
   local v=r.rects[1]
   if r.z<b.levels and r.role~='stairwell' then
    for y=v.y,v.y+v.h-1 do for x=v.x,v.x+v.w-1 do assert(b:floorAt(x,y,b.levels),'Interior has no roof above') end end
   end
   local expected=({bedroom='bed',bathroom='toilet',kitchen='kitchen-run',grocery='checkout',convenience='checkout'})[r.role]
   if expected then
    local found=false;for _,f in ipairs(b.furniture)do if f.room==i and (f.kind==expected or expected=='kitchen-run' and f.kind=='compact-kitchen')then found=true end end
    assert(found,family..' lacks '..expected..' in '..v.w..'x'..v.h..' seed '..(1931+count*71)..' facing '..face);essential=essential+1
   end
  end end
  if face=='N' and floors==2 and size[1]<=24 then exported[#exported+1]={name=family..'-'..size[1],family=family,tiles=b.order,rooms=b.rooms,furniture=b.furniture,extras=b.extras,w=b.w,h=b.h,levels=b.levels} end
  count=count+1
 end end end
end
-- Old recipes keep their previous generation modes, including pre-recipe saves.
require 'AzasInfiniteGenerator/Config'
for _,state in ipairs({{terrainRecipe={Seed='old'}},{options={}}})do local r=AIG.worldRecipe(combinedDefaults,state);assert(r.Town_FamilyLayouts==1 and r.Hamlets==false)end
-- Explicitly impossible family room counts take the existing flexible route.
local fallback=D.new(options{FamilyLayouts=2,family='porch',FloorsMin=2,FloorsMax=2,RoomsMin=4,RoomsMax=4},1199,24,24,'N',false)
assert(fallback.familyFallback and not fallback.family,'No constrained-layout fallback')
REPORT={buildings=count,privateDoorChecks=privacy,essentialFixtures=essential,roofCoverage=true,legacyRecipes=true,liveGameplay=false}
EXPORT=exported
