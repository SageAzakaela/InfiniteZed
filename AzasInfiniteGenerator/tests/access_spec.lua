local D=require 'AIGTown/Building'
local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
local U=require 'AIGTown/Util'
local V=require 'AIGTown/Access'
local O=require 'AIGTown/Options'
local o=B.options(combinedDefaults)
assert(o.ParcelVariation==65 and o.AccessCheck==2)
local count=0
local co=coroutine.create(function()
 for seed=1,48 do for _,face in ipairs({'N','E','S','W'}) do
  local settings=U.copy(o)
  if seed%3==0 then settings.BurnedBuildings=100;settings.FullyBurned=50 end
  if seed%5==0 then settings.StoreyHeight=2;settings.Balconies=100;settings.FireEscapes=100 end
  if seed%7==0 then settings.Decoration=100;settings.Furniture=150;settings.Trash=100;settings.Overgrowth=100;settings.Vines=100 end
  local b=D.new(settings,1391+seed,12+seed%4*2,18+seed%5*2,face,false)
  assert(b.accessChecked,b.accessError);count=count+1
 end end
 for _,face in ipairs({'N','E','S','W'}) do assert(D.new(o,91,7,5,face,true).accessChecked);count=count+1 end
 local high=U.copy(o);high.StoreyHeight=3;high.FloorsMin=8;high.FloorsMax=9;high.Balconies=100;high.FireEscapes=100;high.RoofLounges=100;high.Penthouses=100;high.RoofGardens=100
 for _,face in ipairs({'N','E','S','W'}) do assert(D.new(high,211,18,26,face,false).accessChecked);count=count+1 end
 for i=1,20 do
  local settings=U.copy(o);settings.Seed=U.hash(o.Seed,i,0,514);settings.Fences=100;settings.Trees=100
  local g=G.new(settings);local ax,ay=g:axisAt(1,32768),g:axisAt(2,32768)
  local q={x=ax.at,y=ay.at,w=ax.size,h=ay.size,ix=ax.index,iy=ay.index,key=ax.at..'_'..ay.at}
  local p,problem=g:build(q);assert(p and p.accessChecked,problem);count=count+1
 end
 -- The inspector must reject real faults, not simply approve all plans.
 local plain=U.copy(o);plain.AccessCheck=1;plain.FloorsMin=2;plain.FloorsMax=2
 local b=D.new(plain,1439,14,22,'N',false)
 local s=b.stairs[1];b:add(s[1],s[2]-1,s[3]+1,'carpentry_01_16')
 -- Return to a non-yielding check below for expected failures.
 BROKEN=b
end)
while coroutine.status(co)~='dead' do local ok,msg=coroutine.resume(co);assert(ok,msg) end
local pause=U.pause;U.pause=function()end
assert(V.building(BROKEN),'Blocked stair landing was accepted')
U.pause=pause
REPORT={accessPlans=count,blockedLandingRejected=true,liveGameplay=false}
print('PASS: '..count..' furnished building/block access checks and blocked landing rejection')
