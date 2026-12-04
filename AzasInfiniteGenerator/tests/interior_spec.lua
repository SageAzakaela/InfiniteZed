local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
local B=require 'AIGTown/Bridge'
local D=require 'AIGTown/Building'
local P=require 'AIGTown/Plan'
local I=require 'AIGTown/Interiors'
local V=require 'AIGTown/Access'
U.pause=function()end
local base=B.options(combinedDefaults)
local function opts(extra)local o=U.copy(base);for k,v in pairs(extra or {})do o[k]=v end;return o end
local essential={bedroom='bed',penthouse='bed',kitchen='kitchen',bathroom='toilet'}
local missing={}
local function inspect(b)
 assert(not b.accessError,b.accessError)
 for _,f in ipairs(b.furniture)do
  if f.wall then
   local w=f.wall;local t=b:get(w.x+(w.face=='W' and w.w or 0),w.y+(w.face=='N' and w.h or 0),w.z)
   assert(I.canRelocate(b,f,0,0),'Wall attachment lost: '..f.kind..' '..w.x..','..w.y..','..w.z..' '..w.face..' tiles='..table.concat(t and t.stack or {},',')..' burn='..tostring(b.o.BurnedBuildings))
  end
  local grid={};local origin
  for _,q in ipairs(f.items)do
   local t=b:get(q[1],q[2],q[3]);local found=false
   for _,s in ipairs(t.stack)do if s==q[4]then found=true end end
   assert(found,'Incomplete recorded furniture group: '..f.kind)
   local pos=A.props[q[4]].SpriteGridPos
   if pos then
    local gx,gy=string.match(pos,'^(%d+),(%d+)$');gx=tonumber(gx);gy=tonumber(gy)
    local anchor=U.key(q[1]-gx,q[2]-gy,q[3]);assert(not origin or origin==anchor,'Mismatched multi-tile furniture coordinates');origin=anchor;grid[pos]=true
   end
   if A.props[q[4]].IsTableTop then
    local support=false
    for _,s in ipairs(t.stack)do local p=A.props[s];if p.IsTable and not p.IsTableTop then support=true end end
    assert(support,'Unsupported tabletop furniture '..q[4])
   end
  end
  if origin then
   assert(grid['0,0'],'Furniture assembly missing its origin')
   if f.wall then for y=0,f.wall.h-1 do for x=0,f.wall.w-1 do assert(grid[x..','..y],'Incomplete native sprite grid') end end end
  end
 end
 if (b.o.BurnedBuildings or 0)==0 and (b.o.BrokenFurniture or 0)==0 then
  for i,r in ipairs(b.rooms)do if essential[r.role]then
   local found=false;for _,f in ipairs(b.furniture)do if f.room==i then
    if f.kind==essential[r.role] or r.role=='kitchen' and (f.kind=='kitchen-run' or f.kind=='compact-kitchen' or f.kind=='sink')then found=true end
   end end
   if not found then missing[r.role]=(missing[r.role]or 0)+1 end
  end end
 end
 local seen={}
 for _,e in ipairs(b.extras)do if e[1]=='D' and require('AIGTown/StoryLoot').profiles[e[5]] then
  local key=U.key(e[2],e[3],e[4]);assert(not seen[key],'Overlapping surface stories');seen[key]=true
  assert(I.surface(b,e[2],e[3],e[4],e[6]),'Loose items on a removed or occupied surface')
 end end
end
local roles={'kitchen','bedroom','bathroom','livingroom','homeoffice','laundry','grocery','workshop','music','gallery','library','seedlibrary','foodhall'}
local exports={};local counts={};local fixtures=0
local sizes={kitchen={10,5},bedroom={5,6},bathroom={4,4},livingroom={8,8},homeoffice={6,6},laundry={7,6},grocery={8,8},workshop={8,8},music={8,8}}
for _,role in ipairs(roles)do for seed=1,8 do
 local size=sizes[role]or {10,10};local w,h=size[1]+(seed-1)%3,size[2]+(seed-1)%2;local dx=2+math.floor(w/2)
 local b=setmetatable(P.new(0,0,w+4,h+4),D)
 b.o=opts{Furniture=160,Decoration=180,Stories=100,BrokenFurniture=0,BurnedBuildings=0,Decay=0,Trash=0,Vines=0};b.rng=U.rng(seed*991);b.style=seed*73;b.taste='reader';b.flags={};b.rooms={};b.owner={};b.reserved={};b.occupied={};b.furniture={};b.doors={};b.stairs={};b.levels=1
 local ri=b:room(role,2,2,w,h,0)
 for y=2,h+1 do for x=2,w+1 do b:put(x,y,0,{b.rooms[1].floor});b.owner[U.key(x,y)]=ri end end
 for x=2,w+1 do b:add(x,2,0,'walls_interior_house_01_17');b:add(x,h+2,0,'walls_interior_house_01_17')end
 for y=2,h+1 do b:add(2,y,0,'walls_interior_house_01_16');b:add(w+2,y,0,'walls_interior_house_01_16')end
 b:put(dx,2,0,{b.rooms[1].floor,'walls_interior_house_01_27',A.doors[1][2]});b:reserveDoor{x=dx,y=2,z=0,n=true}
 b:decorate();b:condition();b:activities();I.details(b)
 b.accessError=V.building(b);inspect(b);fixtures=fixtures+1
 assert(#b.furniture>0,role..' is empty')
 for _,f in ipairs(b.furniture)do counts[f.kind]=(counts[f.kind]or 0)+1 end
 if seed==1 then exports[#exports+1]={name=role,tiles=b.order,extras=b.extras,rooms=b.rooms,furniture=b.furniture,w=b.w,h=b.h} end
end end
for _,kind in ipairs({'bed','sofa','kitchen-run','desk-and-chair','laundry-run','music-station','dining-set','workshop','shower','bedside-table','coffee-table'})do assert(counts[kind]and counts[kind]>0,'No '..kind)end
local buildings=0
for seed=1,16 do for _,face in ipairs({'N','E','S','W'})do
 local b=D.new(opts{FloorsMin=2,FloorsMax=2,Furniture=200,Decoration=200,Stories=100,BrokenFurniture=seed%3==0 and 35 or 0,BurnedBuildings=seed%5==0 and 100 or 0,Additions=0},seed*1709,12+(seed%4)*4,20+(seed%3)*4,face,false)
 inspect(b);buildings=buildings+1
end end
-- Missing support and a newly blocked usable side are explicitly rejected.
do
 local b=D.new(opts{FloorsMin=1,FloorsMax=1,Furniture=200,BurnedBuildings=0,BrokenFurniture=0},4491,18,24,'N',false)
 local f;for _,v in ipairs(b.furniture)do if #v.clear>0 then f=v;break end end
 local q=f.clear[1];b:add(q[1],q[2],q[3],'carpentry_01_16');assert(V.building(b),'Blocked furniture access accepted')
end
for role in pairs(missing) do error('A furnished room is missing essential furniture: '..role) end
do
 local b=D.new(opts{FloorsMin=1,FloorsMax=1,Furniture=0,Decoration=0,BurnedBuildings=0,BrokenFurniture=0},330,18,24,'E',false)
 assert(#b.furniture==0 and not b.features.interiorDecor,'Disabled furniture/decor controls were ignored')
end
require 'AzasInfiniteGenerator/Config'
assert(AIG.worldRecipe(combinedDefaults,{terrainRecipe={Seed='old'}}).Town_InteriorPolish==1)
REPORT={roomFixtures=fixtures,completeBuildings=buildings,kinds=counts,missingEssential=missing,tabletopSupports=true,surfaceStories=true,furnitureAccess=true,legacyFallback=true,liveGameplay=false}
EXPORT=exports
