local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
require 'AzasInfiniteGenerator/Config'
local checks=0
for _,seed in ipairs({'12345','another town','Aza café'}) do
 for _,blocks in ipairs({{80,128},{64,128},{128,256}}) do
  local values={};for k,v in pairs(combinedDefaults) do values[k]=v end
  values.Seed=seed;values.TownShape=2;values.TownSizeMin=2;values.TownSizeMax=2
  values.Town_BlockMin=blocks[1];values.Town_BlockMax=blocks[2]
  assert(AIG.configure(values),AIG.error)
  assert(AzasInfiniteGenerator.townAt(32771,32771),'Starting block missing for '..seed)
  local planner=G.new(B.options(values))
  for ry=-1,1 do for rx=-1,1 do
   local ox,oy=32768+rx*1536,32768+ry*1536
   for y=oy,oy+520,8 do for x=ox,ox+520,8 do
    local q=planner:locate(math.floor(x/8),math.floor(y/8))
    assert((q~=nil)==AzasInfiniteGenerator.townAt(x,y),'Ownership differs: '..seed..' '..x..','..y)
    if q then assert(AzasInfiniteGenerator.townAt(q.x+q.w-1,q.y+q.h-1),'Native/Lua block width differs') end
    checks=checks+1
   end end
  end end
 end
end
local old={options={Seed=7}}
local values={TownShape=2,RoadEarthworks=true,LotEarthworks=true}
local restored=AIG.worldRecipe(values,old)
assert(restored.TownShape==1 and not restored.RoadEarthworks and not restored.LotEarthworks,'Old save adopts new construction rules')
assert(values.TownShape==2 and values.RoadEarthworks,'Old save migration mutated Sandbox defaults')
assert(restored.TownLinkStyle==1 and restored.CompactTownReservations==false and restored.Town_ParcelVariation==0 and restored.Town_AccessCheck==1,'Old save adopts new street/lot/access rules')
local frozen={terrainRecipe={TownShape=2,RoadEarthworks=false,LotEarthworks=true,Seed='saved'}}
restored=AIG.worldRecipe(values,frozen)
assert(restored.Seed=='saved' and restored.RoadEarthworks==false,'Saved recipe changed')
assert(restored.TownLinkStyle==1 and restored.CompactTownReservations==false,'Old frozen recipe adopts new defaults')
restored.Seed='changed';assert(frozen.terrainRecipe.Seed=='saved','Restored recipe aliases saved data')
print('PASS: '..checks..' actual Kahlua/native block ownership checks across seeds, block sizes, regions and boundaries; old-save migration and frozen recipe isolation')
