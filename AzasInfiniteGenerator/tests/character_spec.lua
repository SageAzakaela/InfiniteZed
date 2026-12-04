local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
local P=require 'AIGTown/Plan'
local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
local N=require 'AIGTown/Neighborhood'
local D=require 'AIGTown/Building'
local Q=require 'AIGTown/Courtyards'
local V=require 'AIGTown/Access'
local S=require 'AIGTown/StoryLoot'
local o=B.options(combinedDefaults)
U.pause=function()end
local exported={};local farms,courts,buildings,sceneCount=0,0,0,0
local function patch(changes) local out=U.copy(o);for k,v in pairs(changes) do out[k]=v end;return out end
local function field(w,h,options,seed)
 local g=G.new(options);g.rng=U.rng(seed or 97)
 local p=P.new(32768,32768,w+12,h+12)
 for y=0,p.h-1 do for x=0,p.w-1 do
  p:put(x,y,0,{'floors_exterior_natural_01_0'})
  if x<3 or y<3 or x>=p.w-3 or y>=p.h-3 then g:pave(p,x,y,1,1,g.walk) end
 end end
 return g,p,{x=6,y=6,w=w,h=h}
end
local function connected(g,p)
 for _,e in ipairs(p.entries) do g:route(p,e) end
 local problem=V.block(p);assert(not problem,problem)
end
for _,size in ipairs({{22,24},{28,30},{40,48},{74,80}}) do
 for _,animals in ipairs({0,100}) do for _,density in ipairs({25,100}) do
  local g,p,v=field(size[1],size[2],patch{FarmLayout=2,AnimalFarms=animals,FarmDensity=density,Furniture=100},97)
  g:farm(p,v);connected(g,p);farms=farms+1
  assert(v.cropCount>0 and v.cropCount<=512)
  local count=0;local kinds={};local spots={};local troughs=0
  for _,e in ipairs(p.extras) do
   if e[1]=='C' then
    count=count+1;kinds[e[4]]=true;local key=U.key(e[2],e[3]);assert(not spots[key]);spots[key]=true
    assert(e[2]>v.x and e[2]<v.x+v.w-1 and e[3]>v.y and e[3]<v.y+v.h-1)
    local bed
    for _,b in ipairs(v.beds) do if e[2]>=b.x and e[2]<b.x+b.w and e[3]>=b.y and e[3]<b.y+b.h then bed=b end end
    assert(bed and bed.crop==e[4],'Crop breaks its bed identity')
    assert(p:get(e[2],e[3],0).stack[1]=='floors_exterior_natural_01_16')
   elseif e[1]=='T' then troughs=troughs+1 end
  end
  assert(count==v.cropCount)
  assert(troughs==(v.farmKind=='mixed farm' and 2 or 0))
  if size[1]==40 and density==100 then
   local n=0;for _ in pairs(kinds)do n=n+1 end;assert(n>=8)
   exported[#exported+1]={name=v.farmKind,tiles=p.order,extras=p.extras,parcels={v},w=p.w,h=p.h}
  end
 end end
end
do
 local g,p,v=field(28,30,patch{FarmLayout=2,AnimalFarms=100,Furniture=0,Stories=0})
 g:farm(p,v);connected(g,p);farms=farms+1
 for _,e in ipairs(p.extras) do assert(e[1]~='D','Scenes leaked through zero stories') end
end
for theme=2,7 do
 local settings=patch{Character=2,Theme=theme,Stories=100,FloorsMin=3,FloorsMax=3,CommercialMin=1,CommercialMax=1,RoomsMin=2,RoomsMax=6,Bedrooms=50}
 local n=N.forBlock(settings,32780,32780);local same=N.forBlock(settings,32799,32820)
 assert(n.theme==same.theme and n.neighborhoodSeed==same.neighborhoodSeed)
 for _,face in ipairs({'N','E','S','W'}) do
  local b=D.new(N.forBuilding(n,161,n.theme.destination),161,18,24,face,false)
  assert(b.accessChecked,b.accessError);buildings=buildings+1
  local destination=false;local private={};local sceneAt={}
  for _,r in ipairs(b.rooms) do if r.role==n.theme.destination then destination=true end;if r.role=='bedroom' then private[r.z]=true end end
  assert(destination,'Destination lost its ground-floor purpose');assert(private[1] and private[2],'Residential floors lost private bedrooms')
  for _,e in ipairs(b.extras) do if e[1]=='D' and S.profiles[e[5]] then
   local key=U.key(e[2],e[3],e[4]);assert(not sceneAt[key],'Two stories compete for one surface');sceneAt[key]=true
   if e[5]==n.theme.scene then sceneCount=sceneCount+1 end
  end end
 end
end
assert(sceneCount>12,'Activity scenes rarely occur')
-- The default 1-in-18 destination interval must not coincide with the 1-in-9 farms.
do
 local settings=N.forBlock(patch{FarmEvery=9,LandmarkEvery=18,CourtyardGroups=0,Cottages=0,Parks=0},32768,32768)
 local g=G.new(settings);g.rng=U.rng(63);g.o.Parks=0
 local original=D.new;local destinations=0
 D.new=function(o,seed,w,h,face,cottage)
  if o.destination then destinations=destinations+1 end
  return {w=w+4,h=h+4}
 end
 local farm=g.farm;g.farm=function()end
 for seed=1,50 do for index=1,8 do
  -- No geometry needed here: inspect the real lot decision before stamping.
  local p={features={},extras={},entries={},get=function()return nil end,stamp=function()end,extra=function()end}
  g:lot(p,{x=6,y=6,w=40,h=48},index,seed)
 end end
 D.new=original;g.farm=farm
 assert(destinations>5,'Farms suppress all default destinations')
end
for _,height in ipairs({40,55,70}) do for seed=1,4 do
 local settings=N.forBlock(patch{Character=2,Theme=4,FloorsMin=2,FloorsMax=4,RoomsMin=2},32770,32770)
 local g,p,v=field(52,height,settings,seed)
 assert(Q.build(g,p,v,seed));connected(g,p);courts=courts+1
 assert(#p.buildings==(height==40 and 2 or 3))
 if seed==1 then exported[#exported+1]={name=v.courtKind,tiles=p.order,extras=p.extras,parcels={v},w=p.w,h=p.h} end
end end
do
 local original=patch{Character=1};assert(N.forBlock(original,0,0)==original and N.forBuilding(original,0)==original)
 local green=N.forBlock(patch{Character=2,Greenery=0,Maintenance=100},0,0)
 assert(green.Trees==0 and green.Planting==0 and green.Trash==0 and green.Decay==0 and green.StreetWear==0)
 local low=N.forBlock(patch{Character=2,Greenery=100,Maintenance=0,Trash=50},0,0);assert(low.Trees>=o.Trees and low.Trash==75)
 local explicit=N.forBlock(patch{Character=2,Theme=3,Consistency=100,Eccentricity=0,Exterior=5,Floors=4},0,0)
 local b=N.forBuilding(explicit,7);assert(b.Exterior==5 and b.Floors==4)
 explicit.Exterior=1;explicit.Floors=1;b=N.forBuilding(explicit,7);assert(b.Exterior==explicit.theme.exterior and b.Floors==explicit.theme.floor)
 local width,kind=N.street(patch{StreetPattern=3},{x=32768,y=32800,ix=1,iy=1},1);assert(width==o.RoadWidth and kind=='main')
 width,kind=N.street(patch{StreetPattern=3},{x=32800,y=32800,ix=1,iy=1},1);assert(kind=='walk' and width==o.SidewalkWidth)
 width,kind=N.street(patch{StreetPattern=2,CommunalSpace=0},{x=32800,y=32800,ix=1,iy=1},1);assert(kind=='lane' and width==3)
 width,kind=N.street(patch{StreetPattern=1},{x=32800,y=32800,ix=1,iy=1},1);assert(kind=='main' and width==o.RoadWidth)
end
require 'AzasInfiniteGenerator/Config'
local old=AIG.worldRecipe(combinedDefaults,{terrainRecipe={Seed='old'}})
assert(old.Town_Character==1 and old.Town_FarmLayout==1 and old.Town_StreetPattern==1 and old.Town_CourtyardGroups==0 and old.Town_LandmarkEvery==0)
local current=AIG.worldRecipe(combinedDefaults,nil);assert(current.Town_Character==2 and current.Town_FarmLayout==2)
local blocks=0
for _,mode in ipairs({'farms','destinations','courtyards'}) do for seed=1,3 do
 local settings=patch{Seed=seed*9719,BlockMin=128,BlockMax=128,LotsMin=4,LotsMax=4,FloorsMin=2,FloorsMax=3,Fences=100,Trees=100,StreetPattern=3,CommunalSpace=80}
 settings.FarmEvery=mode=='farms' and 1 or 0;settings.LandmarkEvery=mode=='destinations' and 1 or 0;settings.CourtyardGroups=mode=='courtyards' and 100 or 0
 local g=G.new(settings);local ax,ay=g:axisAt(1,32768),g:axisAt(2,32768)
 if mode=='courtyards' then g.grids=function()return {{2,2}}end end
 local p,err=g:build{x=ax.at,y=ay.at,w=ax.size,h=ay.size,ix=ax.index,iy=ay.index,key=ax.at..'_'..ay.at}
 assert(p and p.accessChecked,err);blocks=blocks+1
  if mode=='farms' then assert(p.features.workingFarms==4,'farm count') elseif mode=='destinations' then assert(p.features.destinations==4,'destination count') else assert(p.features.courtyards==4,'courtyard count '..tostring(p.features.courtyards)) end
 -- A generator reused for another block must not repeatedly scale its base options.
 assert(g.baseOptions.Trees==100)
end end
REPORT={farmLayouts=farms,courtyardLayouts=courts,destinationBuildings=buildings,activityScenes=sceneCount,integratedBlocks=blocks,sliderAndLegacyChecks=true,liveGameplay=false}
EXPORT=exported
