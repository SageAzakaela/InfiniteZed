local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
local U=require 'AIGTown/Util'
U.pause=function()end
local settings={};for k,v in pairs(combinedDefaults)do settings[k]=v end
settings.Town_InteriorPolish=1
settings.Town_SpaceUse=1;settings.Town_UtilityLines=1
local o=B.options(settings);local out={}
for seed=1,3 do
 o.Seed=U.hash(8121,seed,0,910);o.FarmEvery=3
 local g=G.new(o);local a,b=g:axisAt(1,32768),g:axisAt(2,32768)
 local p,err=g:build{x=a.at,y=b.at,w=a.size,h=b.size,ix=a.index,iy=b.index,key=a.at..'_'..b.at}
 assert(p,err);out[#out+1]=p
end
EXPORT=out
REPORT={legacyBlocks=3}
