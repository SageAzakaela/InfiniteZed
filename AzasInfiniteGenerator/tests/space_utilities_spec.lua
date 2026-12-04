local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
local B=require 'AIGTown/Bridge'
local D=require 'AIGTown/Building'
local P=require 'AIGTown/Plan'
local G=require 'AIGTown/Planner'
local V=require 'AIGTown/Access'
local M=require 'AIGTown/Utilities'
U.pause=function()end
local base=B.options(combinedDefaults)
local function opts(extra) local o=U.copy(base);for k,v in pairs(extra or {}) do o[k]=v end;return o end
local report={buildings=0,sharedArea=0,legacyHallArea=0,modernHallArea=0,pods=0,spans=0}
local exports={}
for _,size in ipairs({{28,32},{40,44},{64,64}}) do for _,face in ipairs({'N','E','S','W'}) do
 local o=opts{FloorsMin=2,FloorsMax=2,StoreyHeight=1,RoomsMin=2,RoomsMax=2,Additions=0,SpaceUse=2,Furniture=160,Decoration=100,Stories=100,BrokenFurniture=0,BurnedBuildings=0}
 local seed=171+size[1]*73
 local b=D.new(o,seed,size[1],size[2],face,false);assert(not b.accessError,b.accessError);assert(not V.building(b))
 for _,n in ipairs(b.smallCounts) do assert(n==2,'Enclosed room slider changed') end
 local shared=0;local furnished=0
 for i,r in ipairs(b.rooms) do if r.role then
  local v=r.rects[1]
  if r.shared then shared=shared+v.w*v.h;for _,f in ipairs(b.furniture) do if f.room==i then furnished=furnished+1;break end end end
  if r.role=='hall' then report.modernHallArea=report.modernHallArea+v.w*v.h end
 end end
 assert(shared>size[1]*size[2]/2,'Large building leaves unused room slots')
 assert(furnished>=4,'Too few furnished shared areas')
 assert((b.features.interiorPods or 0)>=6,'Few center groups: '..tostring(b.features.interiorPods)..' size '..size[1]..' facing '..face)
 report.sharedArea=report.sharedArea+shared;report.pods=report.pods+(b.features.interiorPods or 0);report.buildings=report.buildings+1
 local old=D.new(opts{FloorsMin=2,FloorsMax=2,StoreyHeight=1,RoomsMin=2,RoomsMax=2,Additions=0,SpaceUse=1,Furniture=0,Decoration=0},seed,size[1],size[2],face,false)
 for _,r in ipairs(old.rooms) do if r.role=='hall' then local v=r.rects[1];report.legacyHallArea=report.legacyHallArea+v.w*v.h end end
 if face=='N' and size[1]==40 then exports[#exports+1]={name='large-building',tiles=b.order,rooms=b.rooms,furniture=b.furniture,w=b.w,h=b.h};exports[#exports+1]={name='old-building',tiles=old.order,rooms=old.rooms,furniture=old.furniture,w=old.w,h=old.h} end
end end
assert(report.modernHallArea<report.legacyHallArea*.6,'Surplus halls remain')
-- A partial roof and a trunk must break the run, and paths must never get a post.
local function street(obstacle)
 local p=P.new(32000,32000,100,100);local g=G.new(opts{UtilityLines=2})
 for y=0,99 do for x=0,99 do p:put(x,y,0,{'floors_exterior_natural_01_0'}) end end
 -- G:lawn uses this exact base grass sprite.
 local e=g.o.RoadWidth+g.o.SidewalkWidth
 if obstacle=='roof' then p:add(e+15,e,1,'roofs_01_22') end
 if obstacle=='tree' then p:add(e+15,e,0,'e_americanholly_1_1') end
 if obstacle=='path' then for y=0,99 do p.paths[U.key(e+5,y)]=true end end
 if obstacle=='blocked' then for y=0,99 do for x=0,99 do p.blocked[U.key(x,y)]=true end end end
 M.build(g,p)
 local posts={};local wires=0
 for _,t in ipairs(p.order) do for _,s in ipairs(t.stack) do
  if s=='lighting_outdoor_01_16' then assert(t.z==0 and not p.paths[U.key(t.x,t.y)],'Stacked post or path blocked');posts[U.key(t.x,t.y)]=0 end
  if string.sub(s,1,18)=='electricity_pylon_' then assert(t.z==1 and (s=='electricity_pylon_163' or s=='electricity_pylon_165'),'Wrong wire height');wires=wires+1 end
 end end
 for _,s in ipairs(p.utilitySpans) do
  local function xy(t)return s.axis==1 and t or e,s.axis==1 and e or t end
  for _,at in ipairs({s.from,s.to}) do local x,y=xy(at);local k=U.key(x,y);assert(posts[k]~=nil,'Wire without support');posts[k]=posts[k]+1 end
  if obstacle=='roof' or obstacle=='tree' then assert(s.axis~=1 or s.to<e+14 or s.from>e+16,'Wire crosses obstruction') end
 end
 for k,n in pairs(posts) do assert(n>0,'Orphan pole') end
 if obstacle=='blocked' then assert(wires==0 and #p.utilitySpans==0) else assert(#p.utilitySpans>0,'No supported spans generated') end
 report.spans=report.spans+#p.utilitySpans
 if not obstacle then exports[#exports+1]={name='utility-spans',tiles=p.order,w=p.w,h=p.h} end
 return #p.utilitySpans
end
local clear=street();assert(street('roof')<clear);assert(street('tree')<clear);street('path');street('blocked')
require 'AzasInfiniteGenerator/Config'
for _,state in ipairs({{terrainRecipe={Seed='old'}},{options={}}}) do
 local s=AIG.worldRecipe(combinedDefaults,state);assert(s.Town_SpaceUse==1 and s.Town_UtilityLines==1)
end
REPORT=report;EXPORT=exports
