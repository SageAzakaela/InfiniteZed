local C=require 'AIGTown/Config'
local Natural=require 'AIGTown/Natural'
local W={}
local function roomName(p,r) return r.name=='emptyoutside' and r.name or 'lcl_'..p.x..'_'..p.y..'_'..r.name end
function W.loaded(cx,cy) return getCell():getChunkForGridSquare(cx*8,cy*8,0)~=nil end
local function registerBuilding(p,b,meta)
  local present=0
  for _,r in ipairs(b.rooms) do
   local a=assert(r.rects[1]);local def=r.name=='emptyoutside' and meta:getEmptyOutsideAt(a.x,a.y,r.z) or meta:getRoomAt(a.x,a.y,r.z)
   if def then
    assert(def:getName()==roomName(p,r) and def:getRects():size()==#r.rects,'Another building occupies this town footprint')
    for i,v in ipairs(r.rects) do local q=def:getRects():get(i-1);assert(q:getX()==v.x and q:getY()==v.y and q:getW()==v.w and q:getH()==v.h,'Saved room shape changed') end
    present=present+1
   end
  end
  assert(present==0 or present==#b.rooms,'Partial town room metadata')
  if present==0 then
   local editor=BuildingRoomsEditor.new();local building=editor:createBuilding()
   for _,r in ipairs(b.rooms) do
    local room=building:createRoom(r.z);room:setName(roomName(p,r))
    for _,a in ipairs(r.rects) do room:addRectangle(a.x,a.y,a.w,a.h) end
   end
   assert(building:isValid(),'Native engine rejected rooms');building:applyChanges(true)
  end
  for _,r in ipairs(b.rooms) do
   local a=r.rects[1];local def=r.name=='emptyoutside' and meta:getEmptyOutsideAt(a.x,a.y,r.z) or meta:getRoomAt(a.x,a.y,r.z)
   assert(def,'Native room registration failed');def:setExplored(true)
   def:getBuilding():setUserDefined(false);def:getBuilding():setAllExplored(true)
  end
end
function W.register(p)
 local ok,meta=pcall(function()
  local grid=getWorld():getMetaGrid()
  grid:getCellOrCreate(math.floor(p.x/256)-grid:getMinX(),math.floor(p.y/256)-grid:getMinY())
  return grid
 end)
 if not ok then return false,meta end
 for _,b in ipairs(p.buildings) do
  local worked,message=pcall(registerBuilding,p,b,meta)
  if not worked then return false,message end
  coroutine.yield()
 end
 return true
end
function W.refresh()
 BuildingRoomsEditor.new():applyChanges(false)
 IsoGridSquare.setRecalcLightTime(-1)
end
function W.forget(p)
 -- Only metadata leaves memory. The native chunk files and player objects
 -- remain on disk. A returning player rebinds rooms from the same saved plan.
 for cy=math.floor((p.y-32)/8),math.floor((p.y+p.h+32)/8) do
  for cx=math.floor((p.x-32)/8),math.floor((p.x+p.w+32)/8) do if W.loaded(cx,cy) then return false end end
 end
 local prefix='lcl_'..p.x..'_'..p.y..'_';local meta=getWorld():getMetaGrid();local changed=false
 for _,b in ipairs(p.buildings) do
  local r=b.rooms[1];local a=r and r.rects[1];local def=a and meta:getRoomAt(a.x,a.y,r.z)
  if def and string.sub(def:getName(),1,#prefix)==prefix then
   local editor=BuildingRoomsEditor.new();editor:init(a.x,a.y)
   local old={};local valid=true
   for i=0,editor:getBuildingCount()-1 do
    local copy=editor:getBuildingByIndex(i);local first=copy:getRoomByIndex(0);local rect=first:getRectangle(0)
    local existing=meta:getRoomAt(rect:getX(),rect:getY(),first:getLevel())
    if not existing or not string.match(first:getName(),'^lcl_') then valid=false;break end
    old[#old+1]={def=existing:getBuilding(),x=rect:getX(),y=rect:getY(),z=first:getLevel(),owned=string.sub(first:getName(),1,#prefix)==prefix,copy=copy}
   end
   if not valid then return changed end -- Preserve rooms authored by the player.
   -- The native editor only creates permanent deletion records for authored
   -- map buildings. These temporary resident definitions are not map deletions.
   for _,entry in ipairs(old) do entry.def:setUserDefined(true);if entry.owned then editor:removeBuilding(entry.copy) end end
   editor:applyChanges(true)
   changed=true
   for _,entry in ipairs(old) do
    local remaining=meta:getRoomAt(entry.x,entry.y,entry.z)
    if remaining then remaining:getBuilding():setUserDefined(false) end
   end
  end
 end
 return true
end
local function natural(o)
 local name=o:getSprite() and o:getSprite():getName() or ''
 -- Natural includes the native erosion bush family's seasonal variants.
 return Natural[name] or string.match(name,'^blends_') or string.match(name,'^vegetation_') or string.match(name,'^e_') or string.match(name,'^d_')
  or string.match(name,'^floors_exterior_') or string.match(name,'^trash_') or string.match(name,'^jumbo_tree_')
end
function W.tile(p,x,y,z,stack)
 local cell=getCell();if not cell:getChunkForGridSquare(x,y,0) then return false end
 local sq=cell:getGridSquare(x,y,z) or cell:createNewGridSquare(x,y,z,false)
 assert(sq,'Unable to allocate live town square')
 local md=sq:getModData();if md.LCL_done then return true end
 local objects=sq:getObjects()
 if not md.LCL_cleared then
  -- Never replace a player's structures, dropped objects, or another map.
  for i=0,objects:size()-1 do
   local o=objects:get(i)
   if not o:getModData().LCL_tag and not natural(o) then
    local name=o:getSprite() and o:getSprite():getName() or '(no sprite)'
    return false,'Preserved unrelated object '..name..' at '..x..', '..y..', level '..z..'. Square left unchanged.'
   end
  end
  for i=objects:size()-1,0,-1 do local o=objects:get(i);if not o:getModData().LCL_tag then sq:RemoveTileObject(o) end end
  md.LCL_cleared=true
 end
 for i,id in ipairs(stack) do
  local name=assert(p.sprites[id],'Unknown palette entry');local tag=tostring(i)..':'..name;local found=false
  for j=0,objects:size()-1 do if objects:get(j):getModData().LCL_tag==tag then found=true;break end end
  if not found then
   local sp=getSprite(name);assert(sp and sp:getName()==name,'Native sprite missing: '..name)
   local before={};for j=0,objects:size()-1 do before[objects:get(j)]=true end
   -- Native factory supplies real doors/windows/stoves/trees/containers,
   -- rather than generic objects that merely look like functional furniture.
   createTile(name,sq)
   for j=0,objects:size()-1 do
    local o=objects:get(j)
    if not before[o] then
     o:getModData().LCL_tag=tag
     if instanceof(o,'IsoDoor') then o:setIsLocked(false);o:setLockedByKey(false,false) end
     if instanceof(o,'IsoWindow') then o:setIsLocked(false) end
     o:addToWorld()
    end
   end
  end
 end
 md.LCL_done=true;md.LCL_block=p.x..'_'..p.y
 sq:RecalcAllWithNeighbours(true);cell:checkHaveRoof(x,y)
 return true
end
function W.supports(sq)
 local objects=sq:getObjects()
 for i=0,objects:size()-1 do
  local o=objects:get(i);local props=o:getSprite() and o:getSprite():getProperties()
  if props and props:has('IsTableTop') and not o:getModData().LCL_support then
   local surface=0
   for j=0,objects:size()-1 do
    local other=objects:get(j);local p=other:getSprite() and other:getSprite():getProperties()
    if p and other~=o and p:has('IsTable') and not p:has('IsTableTop') then surface=math.max(surface,other:getSurfaceOffsetNoTable()) end
   end
   if surface>0 then
    if props:has('IsSurfaceOffset') then surface=surface-(tonumber(props:get('Surface')) or 0) end
    o:setRenderYOffset(surface);o:getModData().LCL_support=true
   end
  end
 end
end
return W
