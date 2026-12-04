local B=require 'AIGTown/Bridge'
local G=require 'AIGTown/Planner'
local U=require 'AIGTown/Util'
local o=B.options(combinedDefaults)
local count,unequal=0,0
for _,sizes in ipairs({{80,128},{64,128},{128,256}}) do
 local options=U.copy(o);options.BlockMin=sizes[1];options.BlockMax=sizes[2]
 local g=G.new(options)
 for _,pattern in ipairs(g.patterns) do for _,w in ipairs(pattern) do for _,h in ipairs(pattern) do
  for _,grid in ipairs(g:grids(w,h)) do for seed=1,12 do
   local p={w=w,h=h};g.rng=U.rng(seed);local lots=g:parcels(p,grid)
   assert(#lots==grid[1]*grid[2] and #lots>=o.LotsMin and #lots<=o.LotsMax)
   local area=0;local shape={}
   for i,v in ipairs(lots) do
    area=area+v.w*v.h;shape[v.w..'_'..v.h]=true
    assert(v.x>=o.RoadWidth+o.SidewalkWidth and v.y>=o.RoadWidth+o.SidewalkWidth and v.x+v.w<=w-o.SidewalkWidth and v.y+v.h<=h-o.SidewalkWidth)
    assert(v.w>=o.WidthMin+10 and v.h>=o.DepthMin+10 or v.h>=o.WidthMin+10 and v.w>=o.DepthMin+10,'Variation shrank a parcel below house minimum')
    for j=1,i-1 do local a=lots[j];assert(v.x+v.w<=a.x or a.x+a.w<=v.x or v.y+v.h<=a.y or a.y+a.h<=v.y,'Overlapping parcels') end
   end
   assert(area==(w-o.RoadWidth-2*o.SidewalkWidth)*(h-o.RoadWidth-2*o.SidewalkWidth),'Parcel coverage has a hole')
   local shapes=0;for _ in pairs(shape)do shapes=shapes+1 end;if shapes>1 then unequal=unequal+1 end
   g.rng=U.rng(seed);local again=g:parcels(p,grid)
   for i,v in ipairs(lots) do local a=again[i];assert(a.x==v.x and a.y==v.y and a.w==v.w and a.h==v.h,'Lot order is unstable') end
   -- Zero variation reproduces the old boundaries exactly and consumes no RNG.
   g.o.ParcelVariation=0;g.rng=U.rng(seed);local before=g.rng.state;local old=g:parcels(p,grid)
   assert(g.rng.state==before,'Legacy parcels changed subsequent building random choices')
   local sx,sy=w-o.RoadWidth-2*o.SidewalkWidth,h-o.RoadWidth-2*o.SidewalkWidth;local edge=o.RoadWidth+o.SidewalkWidth
   for row=0,grid[2]-1 do for col=0,grid[1]-1 do local v=old[row*grid[1]+col+1]
    assert(v.x==edge+math.floor(sx*col/grid[1]) and v.y==edge+math.floor(sy*row/grid[2]))
    assert(v.w==math.floor(sx*(col+1)/grid[1])-math.floor(sx*col/grid[1]) and v.h==math.floor(sy*(row+1)/grid[2])-math.floor(sy*row/grid[2]))
   end end
   g.o.ParcelVariation=o.ParcelVariation;count=count+1
  end end
 end end end
end
assert(unequal>count*.5,'Parcel variation rarely produces variation')
REPORT={parcelLayouts=count,variedLayouts=unequal,legacyRngPreserved=true}
print('PASS: '..count..' parcel layouts with exact coverage, minimum space, separation, determinism and unchanged legacy RNG')
