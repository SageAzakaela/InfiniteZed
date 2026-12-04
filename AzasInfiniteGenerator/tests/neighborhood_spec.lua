local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
local U=require 'AIGTown/Util'
local D=require 'AIGTown/Building'
local P=require 'AIGTown/Plan'
local V=require 'AIGTown/Access'
U.pause=function()end
local o=B.options(combinedDefaults);local counts={home=0,business=0,mixed=0,civic=0};local lots=0;local exported={}
assert(o.SettlementStyle==2 and o.WidthMin==10 and o.DepthMin==12 and o.FloorsMin==1 and o.FloorsMax==2)
local oldfinish=P.finish
function P:finish()
 if #exported<2 then
  exported[#exported+1]={name='neighborhood-'..(#exported+1),w=self.w,h=self.h,x=self.x,y=self.y,tiles=self.order,buildings=self.buildings,features=self.features}
 end
 return oldfinish(self)
end
for seed=1,24 do
 local settings=U.copy(o);settings.Seed=U.hash(o.Seed,seed,0,1981)
 local g=G.new(settings);local ax,ay=g:axisAt(1,32768),g:axisAt(2,32768)
 local p,problem=g:build{x=ax.at,y=ay.at,w=ax.size,h=ay.size,ix=ax.index,iy=ay.index,key=ax.at..'_'..ay.at}
 assert(p and p.accessChecked,problem)
 for _,b in ipairs(p.buildings) do if b.family and string.sub(b.family,1,9)=='separate-' then
  local kind=string.sub(b.family,10);counts[kind]=counts[kind]+1;lots=lots+1
 end end
end
for _,kind in ipairs({'home','business','mixed'}) do assert(counts[kind]>0,'Missing '..kind..' from actual neighborhoods') end
-- Each setting can deliberately select a single ordinary purpose.
for _,kind in ipairs({'home','business','mixed'}) do
 local a=U.copy(o);a.BusinessLots=kind=='business' and 100 or 0;a.MixedLots=kind=='mixed' and 100 or 0;a.FloorsMin=2;a.FloorsMax=2;a.Additions=0
 for seed=1,8 do local b=D.new(a,781+seed,12,16,'N',false);assert(b.purpose==kind and not b.accessError,kind..' share control failed') end
end
local invalid=U.copy(combinedDefaults);invalid.Town_BusinessLots=80;invalid.Town_MixedLots=40;assert(not pcall(B.validate,invalid),'Accepted shares over 100%')
invalid=U.copy(combinedDefaults);invalid.Town_RoomMin=6;invalid.Town_RoomMax=6;assert(not pcall(B.validate,invalid),'Accepted impossible compact rooms')
REPORT={blocks=24,ordinaryBuildings=lots,purposes=counts,shareControls=true,invalidSettingsRejected=true,liveGameplay=false}
EXPORT=exported
