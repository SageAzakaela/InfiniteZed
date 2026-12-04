local U=require 'AIGTown/Util'
local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
local P=require 'AIGTown/Plan'
local V=require 'AIGTown/Access'
local Q=require 'AIGTown/Courtyards'
U.pause=function()end
local settings=U.copy(combinedDefaults)
settings.Seed='12345';settings.Hamlets=true;settings.HamletFrequency=1;settings.Water=0;settings.Hills=0
settings.Town_FloorsMin=2;settings.Town_FloorsMax=3;settings.Town_HamletHomes=4;settings.Town_WidthMin=12;settings.Town_WidthMax=16;settings.Town_DepthMin=18;settings.Town_DepthMax=22
settings.Town_BurnedBuildings=0;settings.Town_BrokenFurniture=0
local lines={};for k,v in pairs(settings)do if k~='Seed' then lines[#lines+1]=k..'='..tostring(v) end end
assert(AzasInfiniteGenerator.configureV2('12345',table.concat(lines,'\n'))=='')
local g=G.new(B.options(settings));local sites,seen={},{}
for y=32768,35840,64 do for x=32768,35840,64 do if #sites<6 and AzasInfiniteGenerator.hamletAt(x,y) then
 local a,b=g:axisAt(1,x),g:axisAt(2,y);local k=a.at..'_'..b.at
 if not seen[k] then seen[k]=true;sites[#sites+1]={x=a.at,y=b.at,w=a.size,h=b.size,ix=a.index,iy=b.index,key=k} end
end end end
assert(#sites>=3,'Need several native hamlet fixtures')
P.finish=function(p)return p end
local exports={};local total=0;local roadChecks=0
for _,site in ipairs(sites)do
 local p,err=g:build(site);assert(p,err);assert(p.kind=='hamlet');assert(#p.buildings>=2 and #p.buildings<=4,'Unexpected hamlet density: '..#p.buildings)
 assert(not V.block(p),'Disconnected hamlet');total=total+#p.buildings
 for y=0,p.h-1 do for x=0,p.w-1 do if AzasInfiniteGenerator.connectorAt(p.x+x,p.y+y,0)then
  assert(p:get(x,y,0).stack[1]==g.road,'Hamlet altered native connecting road');assert(not p.blocked[U.key(x,y)],'Hamlet blocked connecting road');roadChecks=roadChecks+1
 end end end
 if #exports<3 then exports[#exports+1]={name='hamlet-'..#exports,x=p.x,y=p.y,w=p.w,h=p.h,tiles=p.order,rooms={},buildings=p.buildings,entries=p.entries,features=p.features,extras=p.extras} end
end
local courtyards=0
for _,size in ipairs({{64,50},{80,80},{96,72}})do
 local p=P.new(32768,32768,size[1],size[2]);g.rng=U.rng(7812);g.o=B.options(settings)
 for y=0,p.h-1 do for x=0,p.w-1 do p:put(x,y,0,{'floors_exterior_natural_01_0'});if x<2 or y<2 or x>=p.w-2 or y>=p.h-2 then p.paths[U.key(x,y)]=true end end end
 assert(Q.build(g,p,{x=2,y=2,w=p.w-4,h=p.h-4},7823),'Cluster did not fit')
 for _,e in ipairs(p.entries)do assert(g:route(p,e),'Unconnected cluster entrance')end
 assert(not V.block(p),'Cluster paths inaccessible');assert(p.features.courtyardHomes>=2);courtyards=courtyards+1
 exports[#exports+1]={name='courtyard-'..size[1],w=p.w,h=p.h,tiles=p.order,rooms={},buildings=p.buildings,entries=p.entries,features=p.features,extras=p.extras,x=p.x,y=p.y}
end
REPORT={hamlets=#sites,homes=total,retainedRoadTiles=roadChecks,courtyards=courtyards,liveGameplay=false}
EXPORT=exports
