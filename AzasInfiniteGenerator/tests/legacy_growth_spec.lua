local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
local U=require 'AIGTown/Util'
U.pause=function()end
local settings={};for k,v in pairs(combinedDefaults)do settings[k]=v end
for _,key in ipairs({'Growth','Additions','MergeFarms','NatureTrails'})do settings['Town_'..key]=0 end
for _,key in ipairs({'Architecture','FarmVariety','LocalStories','RepairAccess'})do settings['Town_'..key]=1 end
local o=B.options(settings);local out={}
for seed=1,3 do
 o.Seed=U.hash(8121,seed,0,910);o.FarmEvery=3
 local g=G.new(o);local a,b=g:axisAt(1,32768),g:axisAt(2,32768)
 local p,err=g:build{x=a.at,y=b.at,w=a.size,h=b.size,ix=a.index,iy=b.index,key=a.at..'_'..b.at}
 assert(p,err);out[#out+1]=p
end
EXPORT=out
REPORT={legacyBlocks=3}
