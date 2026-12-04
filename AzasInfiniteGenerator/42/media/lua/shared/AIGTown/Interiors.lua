local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
local I={}
local dirs={S={0,1},N={0,-1},E={1,0},W={-1,0}}
local opposite={N='S',S='N',E='W',W='E'}
local chair={{S=0,E=1,N=2,W=3},{S=5,E=4,N=7,W=6},{S=9,E=8,N=11,W=10}}
local tables={6,7,14,15,16,23}
function I.canPlace(b,i,items,clear)
 -- Reject a candidate that cuts off any door route or usable furniture side.
 local r=b.rooms[i];local v=r.rects[1];local z=r.z;local occupied={};local needed={};local start
 for _,q in ipairs(items) do occupied[U.key(q[1],q[2],q[3])]=true end
 for y=v.y,v.y+v.h-1 do for x=v.x,v.x+v.w-1 do local k=U.key(x,y,z)
  if b.reserved[k] and not b.occupied[k] then needed[k]=true;start=start or {x,y} end
 end end
 for _,q in ipairs(clear) do local k=U.key(q[1],q[2],q[3]);if occupied[k] then return false end;needed[k]=true;start=start or {q[1],q[2]} end
 if not start then return true end
 local queue={start};local seen={[U.key(start[1],start[2],z)]=true};local at=1
 while at<=#queue do local q=queue[at];at=at+1
  for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do local x,y=q[1]+d[1],q[2]+d[2];local k=U.key(x,y,z)
   if not seen[k] and b.owner[k]==i and not occupied[k] and not b.occupied[k] then seen[k]=true;queue[#queue+1]={x,y} end
  end
 end
 for k in pairs(needed) do if not seen[k] then return false end end
 return true
end
local function prop(s) return A.props[s] or {} end
local function present(b,x,y,z,s)
 for _,v in ipairs((b:get(x,y,z) or {}).stack or {}) do if v==s then return true end end
 return false
end
function I.surface(b,x,y,z,s)
 local p=prop(s);if not p.IsTable or p.IsTableTop or not tonumber(p.Surface) or not present(b,x,y,z,s) then return false end
 for _,v in ipairs(b:get(x,y,z).stack) do if prop(v).IsTableTop then return false end end
 return true
end
local function wall(b,x,y,z,face,plain)
 local n=face=='N' or face=='S'
 if face=='N' then y=y+1 elseif face=='W' then x=x+1 end
 local t=b:get(x,y,z);if not t then return false end
 local has=false
 for _,s in ipairs(t.stack) do local p=prop(s)
  if p[n and 'DoorWallN' or 'DoorWallW'] or p[n and 'doorN' or 'doorW'] then return false end
  if plain and p[n and 'WindowN' or 'WindowW'] then return false end
  has=has or p[n and 'WallN' or 'WallW'] or p.WallNW or p[n and 'WindowN' or 'WindowW']
 end
 return has
end
local function spots(b,i,w,h,face)
 local v=b.rooms[i].rects[1];local out={}
 if face=='S' or face=='N' then
  for x=v.x,v.x+v.w-w do out[#out+1]={x,face=='S' and v.y or v.y+v.h-h} end
 else
  for y=v.y,v.y+v.h-h do out[#out+1]={face=='E' and v.x or v.x+v.w-w,y} end
 end
 return b.rng:shuffle(out)
end
local function front(x,y,z,w,h,face)
 local out={}
 if face=='N' or face=='S' then for dx=0,w-1 do out[#out+1]={x+dx,face=='S' and y+h or y-1,z} end
 else for dy=0,h-1 do out[#out+1]={face=='E' and x+w or x-1,y+dy,z} end end
 return out
end
local function backWall(b,x,y,z,w,h,face)
 if face=='S' or face=='N' then for dx=0,w-1 do if not wall(b,x+dx,face=='S' and y or y+h-1,z,face,true) then return false end end
 else for dy=0,h-1 do if not wall(b,face=='E' and x or x+w-1,y+dy,z,face,true) then return false end end end
 return true
end
local function attached(b,x,y,z,w,h,face)
 local f=b.furniture[#b.furniture];f.wall={x=x,y=y,z=z,w=w,h=h,face=face};return f
end
function I.canRelocate(b,f,dx,dy)
 local v=f.wall;return not v or backWall(b,v.x+dx,v.y+dy,v.z,v.w,v.h,v.face)
end
local function choose(b,i,kind,face)
 local seed=b.style+i*7
 if kind=='toilet' and (b.purpose=='home' or b.purpose=='mixed' and b.rooms[i].z>0) then
  -- Native variants 8-11 are urinals, despite sharing the generic Toilet property.
  return 'fixtures_bathroom_01_'..(4*(seed%2)+({S=0,E=1,W=2,N=3})[face])
 end
 if kind=='counter' then return 'fixtures_counters_01_'..(8*(seed%2)+({N=1,E=3,S=5,W=7})[face]) end
 if kind=='sink' then return 'fixtures_sinks_01_'..({N=7,E=4,S=5,W=6})[face] end
 if kind=='chair' then return 'furniture_seating_indoor_02_'..chair[seed%#chair+1][face] end
 if kind=='table' then return 'furniture_tables_high_01_'..tables[seed%#tables+1] end
 if kind=='washer' or kind=='dryer' then return 'appliances_laundry_01_'..((kind=='washer' and 4 or 12)+({S=0,E=1,N=2,W=3})[face]) end
 return b:single(kind,face)
end
function I.wallItem(b,i,kind)
 local z=b.rooms[i].z
 for _,face in ipairs(b.rng:shuffle({'S','E','N','W'})) do for _,p in ipairs(spots(b,i,1,1,face)) do
  local x,y=p[1],p[2];local s=choose(b,i,kind,face);local items={{x,y,z,s}}
  if kind=='sink' then table.insert(items,1,{x,y,z,choose(b,i,'counter',face)}) end
  if backWall(b,x,y,z,1,1,face) and b:place(i,items,front(x,y,z,1,1,face),kind) then return attached(b,x,y,z,1,1,face) end
 end end
end
function I.run(b,i,kinds,label)
 local z=b.rooms[i].z
 for _,face in ipairs(b.rng:shuffle({'S','E','N','W'})) do
  local horizontal=face=='N' or face=='S';local w=horizontal and #kinds or 1;local h=horizontal and 1 or #kinds
  for _,p in ipairs(spots(b,i,w,h,face)) do local items={}
   for j,kind in ipairs(kinds) do
    local x,y=p[1]+(horizontal and j-1 or 0),p[2]+(horizontal and 0 or j-1)
    if kind=='sink' then items[#items+1]={x,y,z,choose(b,i,'counter',face)} end
    items[#items+1]={x,y,z,choose(b,i,kind,face)}
   end
   if backWall(b,p[1],p[2],z,w,h,face) and b:place(i,items,front(p[1],p[2],z,w,h,face),label) then attached(b,p[1],p[2],z,w,h,face);return true end
  end
 end
end
function I.assembly(b,i,pool,kind)
 local z=b.rooms[i].z;local units=U.copy(pool);b.rng:shuffle(units)
 for _,u in ipairs(units) do for _,p in ipairs(spots(b,i,u.width,u.height,u.facing)) do
  local x,y=p[1],p[2];local clear=front(x,y,z,u.width,u.height,u.facing);local items={}
  for _,q in ipairs(u.tiles) do for _,s in ipairs(q[3]) do items[#items+1]={x+q[1],y+q[2],z,s} end end
  local choices={clear}
  if kind=='bed' then
   -- Beds need a reachable long side, not only an empty square at the foot.
   choices={front(x,y,z,u.width,u.height,(u.facing=='S' or u.facing=='N') and 'E' or 'S'),front(x,y,z,u.width,u.height,(u.facing=='S' or u.facing=='N') and 'W' or 'N')}
  end
  if backWall(b,x,y,z,u.width,u.height,u.facing) then for _,c in ipairs(choices) do
   if b:place(i,items,c,kind) then
    local f=attached(b,x,y,z,u.width,u.height,u.facing);f.facing=u.facing;f.bounds={x=x,y=y,w=u.width,h=u.height};return f
   end
  end end
 end end
end
function I.dining(b,i)
 local r=b.rooms[i];local v=r.rects[1];local spots={}
 for y=v.y+1,v.y+v.h-2 do for x=v.x+1,v.x+v.w-2 do spots[#spots+1]={x,y} end end;b.rng:shuffle(spots)
 for _,p in ipairs(spots) do for _,vertical in ipairs({true,false}) do
  local x,y,z=p[1],p[2],r.z;local items={{x,y,z,choose(b,i,'table')}};local clear={}
  if vertical then
   items[2]={x,y-1,z,choose(b,i,'chair','S')};items[3]={x,y+1,z,choose(b,i,'chair','N')}
   for dy=-1,1 do clear[#clear+1]={x-1,y+dy,z};clear[#clear+1]={x+1,y+dy,z} end
  else
   items[2]={x-1,y,z,choose(b,i,'chair','E')};items[3]={x+1,y,z,choose(b,i,'chair','W')}
   for dx=-1,1 do clear[#clear+1]={x+dx,y-1,z};clear[#clear+1]={x+dx,y+1,z} end
  end
  if b:place(i,items,clear,'dining-set') then return true end
 end end
end
function I.desk(b,i)
 local pool={};local first={S={26,27},N={30,31},E={25,24},W={29,28}}
 local z=b.rooms[i].z
 for _,face in ipairs(b.rng:shuffle({'S','E','N','W'})) do
  local w=(face=='S' or face=='N') and 2 or 1;local h=w==2 and 1 or 2
  for _,p in ipairs(spots(b,i,w,h,face)) do
   local x,y=p[1],p[2];local c=front(x,y,z,w,h,face);local items={{x,y,z,'furniture_tables_high_01_'..first[face][1]},{x+(w==2 and 1 or 0),y+(h==2 and 1 or 0),z,'furniture_tables_high_01_'..first[face][2]},{c[1][1],c[1][2],z,choose(b,i,'chair',opposite[face])}}
   if backWall(b,x,y,z,w,h,face) and b:place(i,items,{c[2]},'desk-and-chair') then attached(b,x,y,z,w,h,face);return true end
  end
 end
end
function I.music(b,i)
 local z=b.rooms[i].z;local face='S'
 for _,p in ipairs(spots(b,i,2,1,face)) do
  local x,y=p[1],p[2]
  -- The amp graphic is a tabletop object; the matching cabinet supports it.
  if backWall(b,x,y,z,2,1,face) and b:place(i,{{x,y,z,'recreational_01_76'},{x,y,z,'recreational_01_72'},{x+1,y,z,'recreational_01_64'}},front(x,y,z,2,1,face),'music-station') then attached(b,x,y,z,2,1,face);return true end
 end
end
function I.bedside(b,i,f)
 if not f then return end
 local v=f.bounds;local z=b.rooms[i].z;local face=f.facing;local candidates
 if face=='S' or face=='N' then local y=face=='S' and v.y or v.y+v.h-1;candidates={{v.x-1,y},{v.x+v.w,y}}
 else local x=face=='E' and v.x or v.x+v.w-1;candidates={{x,v.y-1},{x,v.y+v.h}} end
 for _,p in ipairs(candidates) do
  if backWall(b,p[1],p[2],z,1,1,face) and b:place(i,{{p[1],p[2],z,b:single('lamp-table',face)}},front(p[1],p[2],z,1,1,face),'bedside-table') then attached(b,p[1],p[2],z,1,1,face);return end
 end
end
function I.coffee(b,i,f)
 if not f then return end
 local v=f.bounds;local face=f.facing;local z=b.rooms[i].z
 local x=face=='E' and v.x+v.w+1 or face=='W' and v.x-2 or v.x
 local y=face=='S' and v.y+v.h+1 or face=='N' and v.y-2 or v.y
 b:place(i,{{x,y,z,'furniture_tables_low_01_18'}},{},'coffee-table')
end
local function artwork(b,i)
 local r=b.rooms[i];local v=r.rects[1];local z=r.z;local amount=b.o.Decoration
 if amount<=0 or r.role=='stairwell' then return end
 local count=0;local used={};local target=math.min(10,1+math.floor((v.w+v.h)*amount/450))
 if r.role=='bathroom' then for _,f in ipairs(b.furniture) do if f.room==i and f.kind=='sink' then for _,q in ipairs(f.items) do local a=prop(q[4])
  if a.CustomName=='Sink' and wall(b,q[1],q[2],z,a.Facing,true) then
   b:add(q[1],q[2],z,'walls_decoration_01_'..({S=5,E=4,N=24,W=25})[a.Facing]);used[U.key(q[1],q[2],z)]=true;count=count+1
  end
 end end end end
 for _,face in ipairs({'S','E'}) do for _,p in ipairs(spots(b,i,1,1,face)) do
  local x,y=p[1],p[2];local k=U.key(x,y,z);local tall=false
  for _,s in ipairs(b:get(x,y,z).stack) do local a=prop(s)
   if a.CustomName=='Shelves' or a.container=='shelves' or a.container=='fridge' or a.CustomName=='Shower' or a.CustomName=='Wardrobe' then tall=true end
  end
  if count<target and not used[k] and not tall and wall(b,x,y,z,face,true) then
   local sprite
   if count==0 then sprite='lighting_indoor_01_'..(face=='S' and 17 or 16)
   else
    local pool={};for _,s in ipairs(A.art[face]) do if string.sub(s,1,17)=='walls_decoration_' or string.sub(s,1,31)=='location_entertainment_gallery_' then pool[#pool+1]=s end end
    sprite=b.rng:pick(pool)
   end
   b:add(x,y,z,sprite);used[k]=true;count=count+1
  end
 end end
 b.features.interiorDecor=(b.features.interiorDecor or 0)+count
end
function I.pods(b,i)
 -- Complete freestanding furniture groups, with a usable side on every aisle.
 -- Coarse candidate cells bound the work even in a 64-tile-wide room.
 local r=b.rooms[i];local role=r.role;local v=r.rects[1];local z=r.z
 if role=='bedroom' or role=='bathroom' or role=='penthouse' or role=='storage' or role=='utility' or role=='study' or role=='diningroom' then return end
 local points={};local aisle=role=='grocery' or role=='convenience' or role=='library' or role=='seedlibrary'
 local stride=aisle and (b.family and 2 or 4) or 3
 for y=v.y,v.y+v.h-stride,stride do for x=v.x,v.x+v.w-stride,stride do points[#points+1]={x+1,y+1} end end
 b.rng:shuffle(points)
 local target=math.min(32,math.max(1,math.floor(v.w*v.h*math.min(200,b.o.Furniture)/3200)))
 local added=0
 for _,p in ipairs(points) do if added>=target then break end
  local x,y=p[1],p[2];local items,clear,kind={},{},'shared-table'
  if role=='grocery' or role=='convenience' or role=='library' or role=='seedlibrary' then
   kind='display-aisle'
   for dx=0,1 do
    -- Verified complete bookcases; the general shelf pool also contains wall shelves.
    items[#items+1]={x+dx,y,z,b.family and 'furniture_shelving_01_43' or choose(b,i,'shelf','N')}
    items[#items+1]={x+dx,y+1,z,b.family and 'furniture_shelving_01_40' or choose(b,i,'shelf','S')}
    clear[#clear+1]={x+dx,y-1,z};clear[#clear+1]={x+dx,y+2,z}
   end
   for dy=-1,2 do clear[#clear+1]={x-1,y+dy,z};clear[#clear+1]={x+2,y+dy,z} end
  elseif role=='workshop' or role=='repairhall' then
   kind='shared-workbench';items={{x,y,z,'crafted_04_96'},{x+1,y,z,'crafted_04_97'}}
   for dx=0,1 do clear[#clear+1]={x+dx,y+1,z} end
  else
   local lounge=role=='livingroom' or role=='music' or role=='rehearsalhall'
   kind=lounge and 'conversation-set' or role=='homeoffice' and 'shared-desk' or 'shared-table'
   items={{x,y,z,lounge and 'furniture_tables_low_01_18' or choose(b,i,'table')},{x,y-1,z,choose(b,i,'chair','S')},{x,y+1,z,choose(b,i,'chair','N')}}
   for dy=-1,1 do clear[#clear+1]={x-1,y+dy,z};clear[#clear+1]={x+1,y+dy,z} end
  end
  if b:place(i,items,clear,kind) then added=added+1 end
 end
 b.features.interiorPods=(b.features.interiorPods or 0)+added
end
function I.checkout(b,i)
 local r=b.rooms[i];local v=r.rects[1];local candidates={}
 for _,face in ipairs({'N','S','E','W'}) do for y=v.y+1,v.y+v.h-2 do for x=v.x+1,v.x+v.w-2 do candidates[#candidates+1]={x,y,face} end end end
 b.rng:shuffle(candidates)
 for _,size in ipairs({2,1}) do for _,p in ipairs(candidates) do
  local x,y,face=p[1],p[2],p[3];local horizontal=face=='N' or face=='S';local items,clear={},{}
  for j=0,size-1 do local xx,yy=x+(horizontal and j or 0),y+(horizontal and 0 or j)
   items[#items+1]={xx,yy,r.z,choose(b,i,'counter',face)}
   clear[#clear+1]={xx+dirs[face][1],yy+dirs[face][2],r.z}
   clear[#clear+1]={xx-dirs[face][1],yy-dirs[face][2],r.z}
  end
  items[#items+1]={x,y,r.z,'location_shop_accessories_01_'..({E=0,S=1,N=2,W=3})[face]}
  if b:place(i,items,clear,'checkout') then return true end
 end end
 return false
end
function I.decorate(b)
 for i,r in ipairs(b.rooms) do local role=r.role;local v=r.rects[1]
  if role~='hall' and role~='stairwell' and b.rng:chance(b.o.Furniture) then
   if role=='bedroom' or role=='penthouse' then
    local bed=I.assembly(b,i,A.beds,'bed');I.bedside(b,i,bed);I.wallItem(b,i,'dresser')
   elseif role=='bathroom' then
    I.wallItem(b,i,'toilet');I.wallItem(b,i,'sink');I.wallItem(b,i,'shower')
   elseif role=='kitchen' or role=='foodhall' then
    if not I.run(b,i,{'fridge','counter','sink','counter','stove'},'kitchen-run') and not I.run(b,i,{'fridge','sink','counter','stove'},'kitchen-run') then
     if not I.run(b,i,{'fridge','sink','stove'},'compact-kitchen') then
      I.wallItem(b,i,'sink');I.wallItem(b,i,'stove');I.wallItem(b,i,'fridge')
     end
    end
    I.dining(b,i)
   elseif role=='livingroom' then local sofa=I.assembly(b,i,A.sofas,'sofa');I.coffee(b,i,sofa);I.dining(b,i);I.wallItem(b,i,'shelf')
   elseif role=='laundry' then I.run(b,i,{'washer','dryer','counter'},'laundry-run');I.wallItem(b,i,'washer');I.wallItem(b,i,'shelf')
   elseif role=='homeoffice' or role=='study' then I.desk(b,i);I.wallItem(b,i,'shelf')
   elseif role=='utility' then I.run(b,i,{'washer','dryer','counter'},'laundry-run');I.wallItem(b,i,'shelf')
   elseif role=='diningroom' then I.dining(b,i);I.wallItem(b,i,'shelf')
   elseif role=='storage' then I.wallItem(b,i,'shelf');I.wallItem(b,i,'shelf')
   elseif role=='music' or role=='rehearsalhall' then I.music(b,i);I.dining(b,i);I.wallItem(b,i,'shelf')
   elseif role=='workshop' or role=='repairhall' then
    I.assembly(b,i,{{width=2,height=1,facing='S',tiles={{0,0,{'crafted_04_96'}},{1,0,{'crafted_04_97'}}}}},'workshop');I.wallItem(b,i,'shelf');I.dining(b,i)
   elseif role=='grocery' or role=='convenience' then
    if b.family then I.checkout(b,i);if b.o.SpaceUse==2 then I.pods(b,i) end else I.wallItem(b,i,'counter') end
    I.wallItem(b,i,'fridge');I.wallItem(b,i,'shelf');I.wallItem(b,i,'shelf')
   elseif role=='gallery' then b:exhibit(i);I.dining(b,i);I.wallItem(b,i,'shelf')
   elseif role=='library' or role=='seedlibrary' then I.dining(b,i);for n=1,math.min(8,math.max(3,math.floor(v.w*v.h/14))) do I.wallItem(b,i,'shelf') end
   else I.dining(b,i);I.wallItem(b,i,'shelf') end
   if b.o.SpaceUse==2 then
    if not (b.family and (role=='grocery' or role=='convenience')) then I.pods(b,i) end
   else
   for n=1,math.min(6,math.floor(v.w*v.h*b.o.Furniture/2800)) do
    if role=='kitchen' or role=='livingroom' or role=='foodhall' then I.dining(b,i)
    elseif role~='bathroom' and role~='bedroom' and role~='penthouse' then I.wallItem(b,i,'shelf') end
   end end
   if b.o.Decoration>0 then I.wallItem(b,i,'plant') end
  end
  artwork(b,i);U.pause()
 end
end
function I.details(b)
 if b.o.Decoration<=0 or b.o.Stories<=0 then return end
 local sceneFor={bedroom='reader',penthouse='reader',laundry='clothes',homeoffice='reading-circle',library='reading-circle',seedlibrary='seed-exchange',kitchen='shared-supper',foodhall='shared-supper',grocery='market',convenience='market',workshop='repair-project',repairhall='repair-project',music='rehearsal',rehearsalhall='rehearsal',gallery='art-studio',livingroom=b.o.activity or 'host'}
 local used={};local counts={}
 for _,e in ipairs(b.extras) do if e[1]=='D' and require('AIGTown/StoryLoot').profiles[e[5]] then used[U.key(e[2],e[3],e[4])]=true end end
 for _,f in ipairs(b.furniture) do local kind=sceneFor[b.rooms[f.room].role]
  if kind and (counts[f.room] or 0)<math.min(3,math.ceil(b.o.Decoration/70)) then
   for _,q in ipairs(f.items) do local k=U.key(q[1],q[2],q[3])
    if not used[k] and I.surface(b,q[1],q[2],q[3],q[4]) then
     b:scene(q[1],q[2],q[3],kind,q[4]);used[k]=true;counts[f.room]=(counts[f.room] or 0)+1;break
    end
   end
  end
 end
end
return I
