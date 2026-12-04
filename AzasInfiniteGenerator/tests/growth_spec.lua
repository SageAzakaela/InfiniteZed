local U=require 'AIGTown/Util'
local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
local D=require 'AIGTown/Building'
local P=require 'AIGTown/Plan'
local V=require 'AIGTown/Access'
local R=require 'AIGTown/Repair'
local T=require 'AIGTown/Growth'
local o=B.options(combinedDefaults);U.pause=function()end
local function opts(changes)local a=U.copy(o);for k,v in pairs(changes)do a[k]=v end;return a end
local exports={};local additions,blocks,farms,natures=0,0,0,0
for seed=1,10 do for _,face in ipairs({'N','E','S','W'}) do
 local b=D.new(opts{Additions=100,AdditionLimitW=64,Balconies=0,FireEscapes=0,Architecture=2,RepairAccess=2,FloorsMin=3,FloorsMax=3},seed*917,14,24,face,false)
 assert(b.addition,'No connected wing for '..face);assert(b.accessChecked,b.accessError);additions=additions+1
 local v=b.addition;local doors=0;local roof=0
 for _,d in ipairs(b.doors)do if d[3]==0 and d[1]==v.x and not d[4] and d[2]>=v.y and d[2]<=v.y+v.h then doors=doors+1 end end
 assert(doors>0,'Wing has no connecting doorway')
 for y=v.y,v.y+v.h-1 do for x=v.x,v.x+v.w-1 do local t=b:get(x,y,1);local floor,slope=false,false
  for _,s in ipairs(t.stack) do floor=floor or s=='roofs_01_22';slope=slope or string.sub(s,1,12)=='roofs_30_01_' end
  assert(floor and slope,'Incomplete roof band');roof=roof+1
 end end
 if seed==1 then exports[#exports+1]={name='Connected '..face..' wing',tiles=b.order,extras=b.extras,w=b.w,h=b.h,cut=1} end
end end
-- Repair whole recorded furniture groups, not half of a multi-tile furnishing.
do
 local b=D.new(opts{Additions=0,RepairAccess=1,AccessCheck=1},1439,14,22,'N',false)
 local s=b.stairs[1];local ri=b.owner[U.key(s[1],s[2]-1,s[3]+1)]
 local q={s[1],s[2]-1,s[3]+1,'carpentry_01_16'}
 b:add(q[1],q[2],q[3],q[4]);b.furniture[#b.furniture+1]={room=ri,items={q},clear={},kind='test-crate'};b.occupied[U.key(q[1],q[2],q[3])]=true
 assert(V.building(b),'Corrupt landing was accepted');assert(not R.building(b),'Landing repair failed');assert(b.features.repairs>=1)
 local before=#b.order;local d=b.doors[1];local t=b:get(d[1],d[2],d[3]);local keep={};local A=require 'AIGTown/Assets'
 for _,sprite in ipairs(t.stack)do if not A.props[sprite].doorN and not A.props[sprite].doorW then keep[#keep+1]=sprite end end;t.stack=keep
 assert(V.building(b),'Missing door was accepted');assert(not R.building(b),'Declared doorway was not restored')
end
local function field(w,h,settings)
 local g=G.new(settings);g.rng=U.rng(97);local p=P.new(32768,32768,w+12,h+12)
 for y=0,p.h-1 do for x=0,p.w-1 do p:put(x,y,0,{'floors_exterior_natural_01_0'});if x<3 or y<3 or x>=p.w-3 or y>=p.h-3 then g:pave(p,x,y,1,1,g.walk)end end end
 return g,p,{x=6,y=6,w=w,h=h}
end
local kinds={}
for seed=1,12 do
 local g,p,v=field(seed%2==0 and 70 or 40,48,opts{Seed=seed,AnimalFarms=0,FarmVariety=2,Architecture=2})
 g:farm(p,v);for _,e in ipairs(p.entries)do assert(g:route(p,e))end
 assert(not V.block(p));kinds[v.farmKind]=true;farms=farms+1;assert(v.cropCount>0 and v.cropCount<=512)
 if seed<=3 then exports[#exports+1]={name=v.farmKind,tiles=p.order,extras=p.extras,w=p.w,h=p.h} end
end
assert(kinds['grain farm'] and kinds['tree nursery'] and kinds['market garden'])
for _,kind in ipairs({'forest','lake','meadow'}) do
 for seed=1,4 do
  local g,p=field(64,80,opts{Seed=seed,Architecture=2,NatureTrails=100})
  g:wilderness(p,kind);assert(p.features.footbridge==1);assert(not V.block(p),'Trail cut off from public paths');natures=natures+1
  if seed==1 then exports[#exports+1]={name=kind..' trail',tiles=p.order,extras=p.extras,w=p.w,h=p.h}end
 end
end
do
 local g,p=field(22,30,opts{})
 for x=0,p.w-1 do p:add(x,14,0,'fencing_01_5');p.blocked[U.key(x,14)]=true end
 -- Only the north border counts as the target; force a real fence crossing.
 p.paths={};for x=0,p.w-1 do p.paths[U.key(x,0)]=true end
 local entry={x=12,y=20};assert(not g:route(p,entry));assert(R.route(g,p,entry));assert(g:route(p,entry));assert(p.features.repairs>0)
end
local center={x=0,y=0,radius=256};assert(T.density(center,0,0)==1 and T.density(center,256,0)==0)
do
 local g=G.new(opts{MergeFarms=100,Growth=0,FarmEvery=1});local p={x=0,y=0};local lots={{x=8,y=8,w=30,h=40},{x=38,y=8,w=30,h=40},{x=8,y=48,w=30,h=40}}
 T.farms(g,p,lots,91);assert(lots[1].w==60 and lots[2].mergedInto==1 and not lots[3].mergedInto)
end
for seed=1,10 do
 local g=G.new(opts{Seed=seed*173,BlockMin=128,BlockMax=128,LotsMin=4,LotsMax=8,Additions=100,FarmEvery=3,MergeFarms=100,Balconies=0,FireEscapes=0,LandmarkEvery=3,NatureTrails=100})
 local ax,ay=g:axisAt(1,32768),g:axisAt(2,32768)
 local p,err=g:build{x=ax.at,y=ay.at,w=ax.size,h=ay.size,ix=ax.index,iy=ay.index,key=ax.at..'_'..ay.at}
 assert(p and p.accessChecked,err);blocks=blocks+1
 assert(p.features.linkedNotes and p.features.linkedNotes>0,'No real-place stories in mixed block')
end
require 'AzasInfiniteGenerator/Config'
-- Story directions must lead to the actual entrance of another generated parcel.
do
 local L=require 'AIGTown/LocalStories'
 local p={x=1000,y=2000,features={},parcels={{x=0,y=0,w=20,h=20,house=true},{x=20,y=0,w=20,h=20,destination='library'},{x=40,y=0,w=20,h=20,destination='gallery'}},entries={{x=3,y=3},{x=23,y=3}},extras={{'D',5,5,0,'reader',1,1,'Existing text.'}}}
 L.connect(p,opts{LocalStories=2,Stories=0});assert(p.extras[1][8]=='Existing text.')
 L.connect(p,opts{LocalStories=1,Stories=100});assert(p.extras[1][8]=='Existing text.')
 L.connect(p,opts{LocalStories=2,Stories=100})
 assert(p.features.linkedNotes==1)
 assert(string.find(p.extras[1][8],"the lending library, east of here. Street entrance: 1023, 2003.",1,true))
 assert(not string.find(p.extras[1][8],'gallery',1,true),'Story chose a destination without an entrance')
end
local saved=AIG.worldRecipe(combinedDefaults,{terrainRecipe={Seed='old'}})
assert(saved.Town_Growth==0 and saved.Town_Additions==0 and saved.Town_Architecture==1 and saved.Town_RepairAccess==1)
REPORT={connectedWings=additions,farmVarieties=farms,natureLayouts=natures,integratedBlocks=blocks,repairFixtures=3,storyDestinationFixture=true,legacyFallbacks=true,liveGameplay=false}
EXPORT=exports
