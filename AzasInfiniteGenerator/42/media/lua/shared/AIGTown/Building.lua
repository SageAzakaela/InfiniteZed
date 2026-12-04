local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
local P=require 'AIGTown/Plan'
local D={};D.__index=function(t,k)return D[k] or P[k] end
local dirs={N={0,-1},E={1,0},S={0,1},W={-1,0}}
local opposite={N='S',S='N',E='W',W='E'}
local public={hall=true,stairwell=true,livingroom=true,kitchen=true}
local floorChoice={'','floors_interior_tilesandwood_01_40','floors_interior_tilesandwood_01_3','floors_interior_carpet_01_8','floors_exterior_tilesandstone_01_4'}
local shops={{'grocery','convenience','laundry','workshop','music','homeoffice'},{'grocery','convenience'},{'laundry','workshop'},{'music','homeoffice'}}
function D:floor(role)
 if self.o.Floors>1 then return floorChoice[self.o.Floors] end
 local pool=A.floors[({homeoffice='office',study='office',utility='laundry',stairwell='hall',penthouse='bedroom'})[role] or role] or A.floors.livingroom
 return pool[self.style%math.min(12,#pool)+1]
end
function D:room(role,x,y,w,h,z)
 if w<1 or h<1 then return end
 self.rooms[#self.rooms+1]={name='istr_'..role,role=role,z=z,rects={U.rect(x,y,w,h)},floor=self:floor(role)}
 return #self.rooms
end
function D:transform(x,y)
 x=x-2;y=y-2
 if self.facing=='N' then return x+2,y+2 end
 if self.facing=='E' then return self.depth-1-y+2,x+2 end
 if self.facing=='S' then return self.width-1-x+2,self.depth-1-y+2 end
 return y+2,self.width-1-x+2
end
function D:layout()
 local o,r=self.o,self.rng
 if self.cottage then
  self:room('bedroom',2,2,4,5,0);self:room('bathroom',6,2,3,3,0);self:room('hall',6,5,3,2,0)
  return
 end
 if o.SettlementStyle==2 then return require('AIGTown/Domestic').layout(self) end
 if o.FamilyLayouts==2 and require('AIGTown/Families').layout(self) then return end
 local order={};for z=0,self.storeys-1 do order[#order+1]=z end
 if o.CommercialPlacement==2 then r:shuffle(order)
 elseif o.CommercialPlacement==3 then order={};for z=0,self.storeys-1,2 do order[#order+1]=z end;for z=1,self.storeys-1,2 do order[#order+1]=z end end
 local n=r:int(o.CommercialMin,o.CommercialMax)
 if o.LotMix==2 then n=o.CommercialMin elseif o.LotMix==3 then n=o.CommercialMax end
 local commercial={};for i=1,n do commercial[order[i]]=true end;self.commercial= commercial
 if o.destination then commercial[0]=true end
 -- Two-tile central and transverse halls keep private rooms independently accessible.
 local mid=2+math.floor((self.width-2)/2);local slots,halls={},{};local y=10
 local maxSide=o.RoomMax
 for attempt=1,2 do
 slots={};halls={};y=10
 while y+o.RoomMin+2<=self.depth-2 do
  local rh=r:int(o.RoomMin,math.min(maxSide,self.depth-4-y))
  for _,span in ipairs({{2,mid},{mid+2,self.width+2}}) do
   local x=span[1]
   while span[2]-x>=o.RoomMin do
    local rw=r:int(o.RoomMin,math.min(maxSide,span[2]-x));slots[#slots+1]=U.rect(x,y,rw,rh);x=x+rw
   end
   if x<span[2] then halls[#halls+1]=U.rect(x,y,span[2]-x,rh) end
  end
  halls[#halls+1]=U.rect(mid,y,2,rh);halls[#halls+1]=U.rect(2,y+rh,self.width,2);y=y+rh+2
 end
 if y<self.depth-2 then halls[#halls+1]=U.rect(2,y,self.width,self.depth-2-y) end
 if #slots>=o.RoomsMin then break end
 maxSide=o.RoomMin
 end
 assert(#slots>=o.RoomsMin,'This building cannot fit the requested minimum rooms. Increase house size or lower room count/size.')
 for logical=0,self.storeys-1 do
  local z=logical*o.StoreyHeight
  self:room('stairwell',self.width-3,2,5,8,z)
  local shop=commercial[logical] and r:pick(shops[o.ShopMix]) or 'livingroom'
  if o.preferredShop and commercial[logical] and r:chance(70) then shop=o.preferredShop end
  if logical==0 and o.destination then shop=o.destination end
  if o.SpaceUse==2 and self.width>24 then
   -- Broad storefronts have several open public zones rather than one empty strip.
   local count=math.ceil((self.width-5)/14);local x=2
   for j=1,count do local w=math.floor((self.width-5)/count)+(j<=(self.width-5)%count and 1 or 0)
    local role=j==1 and shop or ({'livingroom','library','homeoffice'})[(j+self.style+logical)%3+1]
    local i=self:room(role,x,2,w,8,z);self.rooms[i].shared=true;x=x+w
   end
  else self:room(shop,2,2,self.width-5,8,z) end
  self:room('kitchen',8,self.depth-2,self.width-6,4,z)
  local indices={};for i=1,#slots do indices[i]=i end;r:shuffle(indices)
  local selected={};local count=r:int(o.RoomsMin,math.min(o.RoomsMax,#slots));self.smallCounts[#self.smallCounts+1]=count
  for i=1,count do selected[indices[i]]=true end
  local privatePlaced=false;local sharedRoom
  for i,v in ipairs(slots) do
   local role='hall'
   if selected[i] then
    if commercial[logical] then role=r:pick(shops[o.ShopMix]);if o.preferredShop and r:chance(65) then role=o.preferredShop end
    else local p=r:int(0,99);role=p<o.Bedrooms and 'bedroom' or p<o.Bedrooms+o.Bathrooms and 'bathroom' or 'homeoffice' end
    if o.Character==2 and not commercial[logical] then
     if not privatePlaced and o.Bedrooms>0 then role='bedroom';privatePlaced=true
     elseif role=='homeoffice' and r:chance(o.CommunalSpace or 0) then role='livingroom' end
    end
   end
   local shared=o.SpaceUse==2 and not selected[i]
   if shared then role=({'livingroom','library','homeoffice','workshop'})[(i+self.style+logical)%4+1] end
   local previous=sharedRoom and self.rooms[sharedRoom].rects[1]
   if shared and previous and previous.y==v.y and previous.h==v.h and previous.x+previous.w==v.x then
    previous.w=previous.w+v.w
   else
    local ri=self:room(role,v.x,v.y,v.w,v.h,z);self.rooms[ri].shared=shared or nil
    sharedRoom=shared and ri or nil
   end
  end
  for _,v in ipairs(halls) do self:room('hall',v.x,v.y,v.w,v.h,z) end
  for dz=1,o.StoreyHeight-1 do self:room('stairwell',self.width-3,2,5,8,z+dz) end
  U.pause()
 end
end
function D:rotate()
 for i,r in ipairs(self.rooms) do
  local v=r.rects[1];local a,b=self:transform(v.x,v.y);local c,d=self:transform(v.x+v.w-1,v.y+v.h-1)
  v=U.rect(math.min(a,c),math.min(b,d),math.abs(a-c)+1,math.abs(b-d)+1);r.rects[1]=v
  for x=v.x,v.x+v.w-1 do for y=v.y,v.y+v.h-1 do
   self.owner[U.key(x,y,r.z)]=i;self:put(x,y,r.z,{r.floor})
   if public[r.role] and (r.role=='hall' or r.role=='stairwell') then self.reserved[U.key(x,y,r.z)]=true end
  end end
  U.pause()
 end
end
function D:wallPalette(choice,inner)
 if choice==1 then
  local pool={};for _,p in ipairs(A.walls) do if string.sub(p.stem,1,inner and 14 or 14)==(inner and 'walls_interior' or 'walls_exterior') then pool[#pool+1]=p end end
  return self.rng:pick(pool)
 end
 local specs=inner and {{},{'walls_interior_house_01',16},{'walls_exterior_wooden_02',0},{'walls_exterior_house_01',0},{'walls_commercial_03',48}} or {{},{'walls_exterior_wooden_02',0},{'walls_exterior_house_01',0},{'walls_exterior_house_02',0},{'walls_interior_house_01',16},{'walls_commercial_03',48}}
 return {stem=specs[choice][1],base=specs[choice][2]}
end
function D:reserveDoor(e,passage)
 local x,y,z,n=e.x,e.y,e.z,e.n
 if not passage then self.doors[#self.doors+1]={x,y,z,n} end
 for _,p in ipairs({{x,y},{x-(n and 0 or 1),y-(n and 1 or 0)}}) do
  local i=self.owner[U.key(p[1],p[2],z)]
  if i then
   local v=self.rooms[i].rects[1];local cx,cy=v.x+math.floor(v.w/2),v.y+math.floor(v.h/2)
   for xx=math.min(p[1],cx),math.max(p[1],cx) do self.reserved[U.key(xx,p[2],z)]=true end
   for yy=math.min(p[2],cy),math.max(p[2],cy) do self.reserved[U.key(cx,yy,z)]=true end
  elseif z==0 then self.entries[#self.entries+1]={x=p[1],y=p[2]} end
 end
end
function D:construct()
 local edges,outside,adj,groups={},{},{},{}
 for z=0,self.levels-1 do
  for y=2,self.h-2 do for x=2,self.w-2 do
   local a=self.owner[U.key(x,y,z)]
   for _,n in ipairs({true,false}) do
    local b=self.owner[U.key(x-(n and 0 or 1),y-(n and 1 or 0),z)]
    if a~=b then
     local e={x=x,y=y,z=z,n=n,a=a,b=b};e.key=U.key(x,y,z)..(n and 'N' or 'W');edges[#edges+1]=e
     if not a or not b then outside[#outside+1]=e
     else
      local k=math.min(a,b)..'_'..math.max(a,b)
      if not adj[k] then local g={a=a,b=b,edges={}};adj[k]=g;groups[#groups+1]=g end
      local g=adj[k];g.edges[#g.edges+1]=e
     end
    end
   end
  end end
  U.pause()
 end
 local parent={};for i=1,#self.rooms do parent[i]=i end
 local function root(i) while parent[i]~=i do i=parent[i] end;return i end
 table.sort(groups,function(a,b)
  local aa=(public[self.rooms[a.a].role] or public[self.rooms[a.b].role]) and 0 or 1
  local bb=(public[self.rooms[b.a].role] or public[self.rooms[b.b].role]) and 0 or 1
  if aa~=bb then return aa<bb end
  if math.min(a.a,a.b)~=math.min(b.a,b.b) then return math.min(a.a,a.b)<math.min(b.a,b.b) end
  return math.max(a.a,a.b)<math.max(b.a,b.b)
 end)
 for _,g in ipairs(groups) do
  local ra,rb=self.rooms[g.a].role,self.rooms[g.b].role
  local shared=self.o.SpaceUse==2 and (ra=='hall' or self.rooms[g.a].shared) and (rb=='hall' or self.rooms[g.b].shared)
  if ra=='hall' and rb=='hall' or shared then
   for _,e in ipairs(g.edges) do e.open='open' end;parent[root(g.a)]=root(g.b)
   if shared then self:reserveDoor(g.edges[math.floor(#g.edges/2)+1],true) end
  elseif root(g.a)~=root(g.b) and (not self.family or not ((ra=='bedroom' or ra=='bathroom') and (rb=='bedroom' or rb=='bathroom'))) then parent[root(g.a)]=root(g.b);g.edges[math.floor(#g.edges/2)+1].open='door' end
 end
 local function side(e,f) if self.family then return require('AIGTown/Families').side(e,f) end;return f=='N' and e.n and e.y==2 or f=='S' and e.n and e.y==self.h-2 or f=='W' and not e.n and e.x==2 or f=='E' and not e.n and e.x==self.w-2 end
 local function entrance(z,f,balcony)
  local cand,preferred={},{}
  for _,e in ipairs(outside) do if e.z==z and side(e,f) then
   cand[#cand+1]=e;local role=self.rooms[e.a or e.b].role
   if role~='bedroom' and role~='bathroom' and role~='stairwell' then preferred[#preferred+1]=e end
  end end
  local p=#preferred>0 and preferred or cand
  if #p>0 then local e=p[math.floor(#p/2)+1];e.open='door';if balcony then self.balconyDoors[#self.balconyDoors+1]=e end end
 end
 entrance(0,self.facing,false);entrance(0,opposite[self.facing],false)
 if self.family=='corner-shop' then entrance(0,({N='W',E='N',S='E',W='S'})[self.facing],false) end
 if not self.cottage and self.flags.Balconies then
  for z=self.o.StoreyHeight,self.levels-1,2*self.o.StoreyHeight do
   self.balconies[z]=true;entrance(z,self.facing,true);entrance(z,opposite[self.facing],true)
  end
 end
 if self.escape then
  for z=0,self.levels-1,self.o.StoreyHeight do
   local cand={};for _,e in ipairs(outside) do
    if e.z==z and not e.n and e.x==2 and e.y>=3 and e.y<=self.h-4 and (e.y<4 or e.y>10) then cand[#cand+1]=e end
   end
   if #cand>0 then cand[math.floor(#cand/2)+1].open='door' end
  end
 end
 local edgeMap={};for _,e in ipairs(edges) do edgeMap[e.key]=e end
 for i,e in ipairs(edges) do
  if e.open~='open' then
   local exterior=not e.a or not e.b;local p=exterior and self.outer or self.inner;local op=e.open
   local mate=edgeMap[U.key(e.x,e.y,e.z)..(e.n and 'W' or 'N')]
   if exterior and not op and not mate and ((e.n and e.x or e.y)+self.style)%3==1 then op='window' end
   local offset=op=='door' and (e.n and 11 or 10) or op=='window' and (e.n and 9 or 8) or (e.n and 1 or 0)
   self:add(e.x,e.y,e.z,p.stem..'_'..(p.base+offset))
   if op=='door' then
    local pair=A.doors[(self.style+(e.a or 0)*3+(e.b or 0))%#A.doors+1]
    self:add(e.x,e.y,e.z,pair[e.n and 2 or 1]);self:reserveDoor(e)
   elseif op=='window' then self:add(e.x,e.y,e.z,'fixtures_windows_01_'..(e.n and 1 or 0)) end
  end
  if i%128==0 then U.pause() end
 end
 -- Raise wall shells through genuinely empty double/triple-height storeys.
 if not self.cottage and self.o.StoreyHeight>1 then
  local count=#self.order
  for i=1,count do local t=self.order[i]
   if t.z%self.o.StoreyHeight==0 then for dz=1,self.o.StoreyHeight-1 do
    if not self.owner[U.key(t.x,t.y,t.z+dz)] then for _,s in ipairs(t.stack) do
     if string.sub(s,1,6)=='walls_' then
      local stem,num=string.match(s,'^(.-)_(%d+)$');local p=A.props[s];local base=math.floor(tonumber(num)/16)*16
      if p.DoorWallN or p.WindowN then s=stem..'_'..(base+1) elseif p.DoorWallW or p.WindowW then s=stem..'_'..base end
      self:add(t.x,t.y,t.z+dz,s)
     end
    end end
   end end
   if i%128==0 then U.pause() end
  end
 end
end
function D:flight(x,y,z,metal)
 for dy=0,2 do
  self:add(x,y+dy,z,'fixtures_stairs_01_'..((metal and 13 or 74)-dy))
  local q=self:get(x,y+dy,z+1);local keep={}
  for _,s in ipairs(q and q.stack or {}) do if not A.props[s].solidfloor then keep[#keep+1]=s end end
  self:put(x,y+dy,z+1,keep)
  self:add(x,y+dy,z+1,'fixtures_railings_01_108');self:add(x+1,y+dy,z+1,'fixtures_railings_01_108')
 end
 self:add(x,y+3,z+1,'fixtures_railings_01_109');self.stairs[#self.stairs+1]={x,y,z}
end
function D:single(kind,face) return self.rng:pick(A.single[kind][face or 'S']) end
function D:place(i,items,clear,label)
 clear=clear or {}
 for _,p in ipairs(items) do local k=U.key(p[1],p[2],p[3]);if self.owner[k]~=i or self.occupied[k] or self.reserved[k] then return false end end
 for _,p in ipairs(clear) do local k=U.key(p[1],p[2],p[3]);if self.owner[k]~=i or self.occupied[k] then return false end end
 if self.o.InteriorPolish==2 and not require('AIGTown/Interiors').canPlace(self,i,items,clear) then return false end
 for _,p in ipairs(items) do self:add(p[1],p[2],p[3],p[4]);self.occupied[U.key(p[1],p[2],p[3])]=true end
 for _,p in ipairs(clear) do self.reserved[U.key(p[1],p[2],p[3])]=true end
 self.furniture[#self.furniture+1]={room=i,items=items,clear=clear,kind=label};return true
end
function D:wallItem(i,kind)
 local r=self.rooms[i];local v=r.rects[1];local spots={}
 for x=v.x,v.x+v.w-1 do spots[#spots+1]={x,v.y,'S'};spots[#spots+1]={x,v.y+v.h-1,'N'} end
 for y=v.y,v.y+v.h-1 do spots[#spots+1]={v.x,y,'E'};spots[#spots+1]={v.x+v.w-1,y,'W'} end
 self.rng:shuffle(spots)
 for _,p in ipairs(spots) do
  local x,y,face=p[1],p[2],p[3];local items={{x,y,r.z,self:single(kind,face)}}
  if kind=='sink' then table.insert(items,1,{x,y,r.z,self:single('counter',face)}) end
  if self:place(i,items,{{x+dirs[face][1],y+dirs[face][2],r.z}},kind) then return true end
 end
 return false
end
function D:assembly(i,pool,kind)
 local r=self.rooms[i];local v=r.rects[1];local units=U.copy(pool);self.rng:shuffle(units)
 for _,u in ipairs(units) do
  for _,x in ipairs({v.x,v.x+v.w-u.width}) do for _,y in ipairs({v.y,v.y+v.h-u.height}) do
   local items={};for _,p in ipairs(u.tiles) do for _,s in ipairs(p[3]) do items[#items+1]={x+p[1],y+p[2],r.z,s} end end
   local clear={{x==v.x and x+u.width or x-1,y,r.z}}
   if self:place(i,items,clear,kind) then return true end
  end end
 end
 return false
end
function D:kitchen(i)
 local r=self.rooms[i];local v=r.rects[1];local cand={}
 for _,len in ipairs({5,4}) do for _,face in ipairs({'S','N','E','W'}) do
  local span=(face=='N' or face=='S') and v.w or v.h
  for start=0,span-len do cand[#cand+1]={len,face,start} end
 end end
 self.rng:shuffle(cand)
 for _,c in ipairs(cand) do
  local len,face,start=c[1],c[2],c[3];local kinds=len==5 and {'fridge','counter','sink','stove','counter'} or {'fridge','sink','counter','stove'}
  local items,clear={},{};local counter=self:single('counter',face)
  for j,kind in ipairs(kinds) do
   local x,y
   if face=='N' or face=='S' then x=v.x+start+j-1;y=face=='S' and v.y or v.y+v.h-1
   else x=face=='E' and v.x or v.x+v.w-1;y=v.y+start+j-1 end
   if kind=='sink' then items[#items+1]={x,y,r.z,counter} end
   items[#items+1]={x,y,r.z,kind=='counter' and counter or self:single(kind,face)}
   clear[#clear+1]={x+dirs[face][1],y+dirs[face][2],r.z}
  end
  if self:place(i,items,clear,'kitchen-run') then return true end
 end
 return false
end
function D:seating(i)
 local r=self.rooms[i];local v=r.rects[1];local spots={}
 for x=v.x+1,v.x+v.w-2 do for y=v.y+1,v.y+v.h-2 do spots[#spots+1]={x,y} end end;self.rng:shuffle(spots)
 for _,p in ipairs(spots) do for _,vertical in ipairs({true,false}) do
  local x,y,z=p[1],p[2],r.z;local items={{x,y,z,self:single('table')}}
  if vertical then items[2]={x,y-1,z,self:single('chair','S')};items[3]={x,y+1,z,self:single('chair','N')}
  else items[2]={x-1,y,z,self:single('chair','E')};items[3]={x+1,y,z,self:single('chair','W')} end
  if self:place(i,items,{},'table-and-seating') then return true end
 end end
 return false
end
function D:special(i,kind)
 local r=self.rooms[i];local v=r.rects[1];local z=r.z
 for y=v.y,v.y+v.h-2 do for x=v.x,v.x+v.w-2 do
  local items=kind=='music' and {{x,y,z,'recreational_01_64'},{x+1,y,z,'recreational_01_65'},{x,y+1,z,'recreational_01_69'},{x+1,y+1,z,'recreational_01_72'}} or {{x,y,z,'crafted_04_96'},{x+1,y,z,'crafted_04_97'}}
  if self:place(i,items,kind=='music' and {} or {{x,y+1,z},{x+1,y+1,z}},kind) then return true end
 end end
 return false
end
function D:decorate()
 if self.o.InteriorPolish==2 then return require('AIGTown/Interiors').decorate(self) end
 for i,r in ipairs(self.rooms) do
  local role=r.role;local v=r.rects[1];local z=r.z
  if role~='stairwell' and role~='hall' and self.rng:chance(self.o.Furniture) then
   if role=='bedroom' or role=='penthouse' then self:assembly(i,A.beds,'bed');self:wallItem(i,'dresser')
   elseif role=='bathroom' then self:wallItem(i,'toilet');self:wallItem(i,'sink')
   elseif role=='kitchen' or role=='foodhall' then assert(self:kitchen(i),'Kitchen has no continuous working run');self:seating(i);if role=='foodhall' then self:seating(i);self:seating(i) end
   elseif role=='livingroom' then self:assembly(i,A.sofas,'sofa');self:seating(i);self:wallItem(i,'shelf')
   elseif role=='laundry' then
    for x=v.x,v.x+v.w-1 do self:place(i,{{x,v.y,z,'appliances_laundry_01_0'}},{{x,v.y+1,z}},'washer') end
   elseif role=='music' or role=='workshop' or role=='rehearsalhall' or role=='repairhall' then
    self:special(i,(role=='music' or role=='rehearsalhall') and 'music' or 'workshop');self:seating(i)
    if self.o.Character==2 or self.o.destination then self:wallItem(i,'shelf') end
   elseif role=='gallery' then self:seating(i);self:wallItem(i,'shelf');self:exhibit(i)
   elseif role=='library' or role=='seedlibrary' then
    for j=1,math.max(3,math.floor(v.w*v.h/14)) do self:wallItem(i,'shelf') end
    self:seating(i);self:seating(i)
   elseif role=='grocery' or role=='convenience' then self:wallItem(i,'fridge');self:wallItem(i,'counter');self:wallItem(i,'shelf')
   else self:seating(i);self:wallItem(i,'shelf') end
   for j=1,math.floor(v.w*v.h*self.o.Furniture/2200) do
    if role=='kitchen' or role=='livingroom' or role=='homeoffice' then self:seating(i)
    elseif role~='bathroom' and role~='bedroom' then self:wallItem(i,'shelf') end
   end
   self:wallItem(i,'plant')
  end
  if self.o.Decoration>0 then
   local count=0;local spots={}
   for x=v.x,v.x+v.w-1 do spots[#spots+1]={x,v.y,'S'} end
   for y=v.y,v.y+v.h-1 do spots[#spots+1]={v.x,y,'E'} end;self.rng:shuffle(spots)
   for _,p in ipairs(spots) do
    local t=self:get(p[1],p[2],z);local flag=p[3]=='S' and 'WallN' or 'WallW';local blocked=false
    for _,s in ipairs(t and t.stack or {}) do local pr=A.props[s];if pr.WindowN or pr.WindowW or pr.DoorWallN or pr.DoorWallW then blocked=true end end
    if t and U.has(t.stack,A.props,flag) and not blocked then
     self:add(p[1],p[2],z,self.rng:pick(A.art[p[3]]));count=count+1
     if count>=math.max(1,math.floor(math.min(5,v.w*v.h/14)*self.o.Decoration/100)) then break end
    end
   end
  end
  local corner=self:get(v.x,v.y,z)
  if corner and U.has(corner.stack,A.props,'WallW') then self:add(v.x,v.y,z,'lighting_indoor_01_1') end
  U.pause()
 end
end
function D:exhibit(i)
 local r=self.rooms[i];local v=r.rects[1]
 for y=v.y+1,v.y+v.h-2 do for x=v.x+1,v.x+v.w-2 do
  if self:place(i,{{x,y,r.z,'location_entertainment_gallery_02_52'}},{{x,y+1,r.z}},'sculpture') then return true end
 end end
end
function D:activities()
 if self.o.Character~=2 and not self.o.destination then return end
 if not self.rng:chance(self.o.Stories) then return end
 local chosen={}
 local sceneFor={gallery='art-studio',library='reading-circle',seedlibrary='seed-exchange',rehearsalhall='rehearsal',repairhall='repair-project',foodhall='shared-supper',kitchen='shared-supper',workshop='repair-project',music='rehearsal',homeoffice='reading-circle'}
 for _,f in ipairs(self.furniture) do
  local room=self.rooms[f.room];local kind=sceneFor[room.role] or ((room.role=='livingroom' or room.role=='common') and self.o.activity)
  if kind and not chosen[f.room] then for _,q in ipairs(f.items) do
   local props=A.props[q[4]]
   if props and props.Surface and (props.IsTable or props.container=='counter') and not props.IsTableTop and (self.o.InteriorPolish~=2 or require('AIGTown/Interiors').surface(self,q[1],q[2],q[3],q[4])) then
    -- One authored activity per surface; retain condition effects such as glass.
    local profiles=require('AIGTown/StoryLoot').profiles
    for n=#self.extras,1,-1 do local old=self.extras[n]
     if old[1]=='D' and old[2]==q[1] and old[3]==q[2] and old[4]==q[3] and profiles[old[5]] then table.remove(self.extras,n) end
    end
    self:extra({'D',q[1],q[2],q[3],kind,q[4],tonumber(props.Surface)/96,'Shared neighborhood: '..(self.o.theme and self.o.theme.name or 'Commons')})
    chosen[f.room]=true;break
   end
  end end
 end
end
function D:floorAt(x,y,z)
 local t=self:get(x,y,z);return t and U.has(t.stack,A.props,'solidfloor')
end
function D:openEdge(x,y,z,n)
 local t=assert(self:get(x,y,z));local keep={}
 for _,s in ipairs(t.stack) do
  local p=A.props[s]
  if not (n and (p.WallN or p.WindowN or p.DoorWallN or p.doorN) or not n and (p.WallW or p.WindowW or p.DoorWallW or p.doorW)) then keep[#keep+1]=s end
 end
 t.stack=keep;self:add(x,y,z,self.outer.stem..'_'..(self.outer.base+(n and 11 or 10)))
 self:add(x,y,z,A.doors[self.style%#A.doors+1][n and 2 or 1]);self:reserveDoor({x=x,y=y,z=z,n=n})
end
function D:box(role,v,z)
 local i=self:room(role,v.x,v.y,v.w,v.h,z);local r=self.rooms[i]
 for x=v.x,v.x+v.w-1 do for y=v.y,v.y+v.h-1 do
  self.owner[U.key(x,y,z)]=i;self:put(x,y,z,{r.floor});self:add(x,y,z+1,'roofs_01_22')
  if role=='stairwell' then self.reserved[U.key(x,y,z)]=true end
 end end
 for x=v.x,v.x+v.w-1 do for _,y in ipairs({v.y,v.y+v.h}) do self:add(x,y,z,self.outer.stem..'_'..(self.outer.base+1)) end end
 for y=v.y,v.y+v.h-1 do for _,x in ipairs({v.x,v.x+v.w}) do self:add(x,y,z,self.outer.stem..'_'..self.outer.base) end end
 local candidates={}
 for x=v.x+1,v.x+v.w-2 do
  if self:floorAt(x,v.y-1,z) and not self.roofIndoor[U.key(x,v.y-1)] then candidates[#candidates+1]={x,v.y,true} end
  if self:floorAt(x,v.y+v.h,z) and not self.roofIndoor[U.key(x,v.y+v.h)] then candidates[#candidates+1]={x,v.y+v.h,true} end
 end
 for y=v.y+1,v.y+v.h-2 do
    if self:floorAt(v.x-1,y,z) and (z==0 or not self.roofIndoor[U.key(v.x-1,y)]) then candidates[#candidates+1]={v.x,y,false} end
    if self:floorAt(v.x+v.w,y,z) and (z==0 or not self.roofIndoor[U.key(v.x+v.w,y)]) then candidates[#candidates+1]={v.x+v.w,y,false} end
 end
 assert(#candidates>0,'Roof enclosure needs an accessible door')
 local e=candidates[math.floor(#candidates/2)+1];self:openEdge(e[1],e[2],z,e[3])
 for dx=-1,1 do for dy=-1,1 do self.reserved[U.key(e[1]+dx,e[2]+dy,z)]=true end end
 self.roofCaps[#self.roofCaps+1]={name='emptyoutside',z=z+1,rects={U.copy(v)}}
 return i
end
function D:roof()
 if self.purpose and require('AIGTown/Domestic').roof(self) then return end
 local z=self.levels;self.roofCaps={};self.roofIndoor={};self.terrace={}
 local deck=({'floors_exterior_tilesandstone_01_7','floors_exterior_tilesandstone_01_3','floors_exterior_tilesandstone_01_4','floors_interior_tilesandwood_01_40'})[self.o.Roofs]
 for y=2,self.h-3 do for x=2,self.w-3 do
  if self.owner[U.key(x,y,0)] then self:put(x,y,z,{self.cottage and 'roofs_01_22' or deck}) end
 end end
 if self.cottage then return end
 local core,front
 for _,r in ipairs(self.rooms) do if r.z==0 then
  if r.role=='stairwell' then core=r.rects[1] elseif not front and r.role~='hall' and r.role~='kitchen' then front=r.rects[1] end
 end end
 local planned={core}
 if self.flags.Penthouses and front then planned[#planned+1]=front end
 for _,v in ipairs(planned) do for x=v.x,v.x+v.w-1 do for y=v.y,v.y+v.h-1 do self.roofIndoor[U.key(x,y)]=true end end end
 self:box('stairwell',core,z)
 if #planned>1 then self:box('penthouse',front,z) end
 for zz=0,z-1 do
  self:flight(core.x+1+2*(zz%2),core.y+1,zz,false);U.pause()
 end
 for y=2,self.h-3 do for x=2,self.w-3 do
  if self:floorAt(x,y,z) and not self.owner[U.key(x,y,z)] then
   self.terrace[U.key(x,y)]=true
   for _,e in ipairs({{x,y-1,x,y,true},{x-1,y,x,y,false},{x+1,y,x+1,y,false},{x,y+1,x,y+1,true}}) do
    if not self:floorAt(e[1],e[2],z) then self:add(e[3],e[4],z,'fixtures_railings_01_'..(e[5] and 109 or 108)) end
   end
  end
 end end
 -- Wraparound decks have doors planned before any furniture is placed.
 for zz=1,z do
  if self.balconies[zz] or self.escape then
   for y=0,self.h-1 do for x=0,self.w-1 do
    local on=self.balconies[zz] and (x<2 or y<2 or x>=self.w-2 or y>=self.h-2) or self.escape and x<2 and y>=2 and y<self.h-1
    if on then
     self:add(x,y,zz,deck)
     if x==0 or x==self.w-1 then self:add(x,y,zz,'fixtures_railings_01_108') end
     if y==(self.balconies[zz] and 0 or 2) or y==self.h-1 then self:add(x,y,zz,'fixtures_railings_01_109') end
    end
   end end
  end
  U.pause()
 end
 if self.escape then
  for x=0,1 do for y=2,self.h-2 do self:add(x,y,0,'floors_exterior_tilesandstone_01_8') end end
  for zz=0,z-1 do self:flight(0,5+5*(zz%2),zz,true) end
  -- The escape arrives on the west edge of the rooftop terrace.
  for y=3,self.h-4 do if self.terrace[U.key(2,y)] then
   local t=self:get(2,y,z);local keep={}
   for _,s in ipairs(t.stack) do if s~='fixtures_railings_01_108' then keep[#keep+1]=s end end;t.stack=keep
   self.reserved[U.key(2,y,z)]=true;break
  end end
 end
end
function D:scene(x,y,z,kind,sprite)
 if self.o.InteriorPolish==2 and sprite and not require('AIGTown/Interiors').surface(self,x,y,z,sprite) then return end
 if not self.rng:chance(self.o.Stories) then return end
 local surface=sprite and A.props[sprite] and tonumber(A.props[sprite].Surface) or 0
 self:extra({'D',x,y,z,kind,sprite or '',(surface or 0)/96,''})
end
function D:outdoors()
 if self.cottage then return end
 local minx,miny,maxx,maxy=999,999,0,0
 if not self.family then
 local points={};for x=2,7 do for y=self.depth-2,self.depth+1 do local xx,yy=self:transform(x,y);points[#points+1]={xx,yy}
  local stack={'floors_exterior_tilesandstone_01_8'}
  if self.o.InteriorPolish==2 then for _,s in ipairs((self:get(xx,yy,0) or {}).stack or {}) do if not A.props[s].solidfloor then stack[#stack+1]=s end end end
  self:put(xx,yy,0,stack)
 end end
 for _,p in ipairs(points) do minx=math.min(minx,p[1]);maxx=math.max(maxx,p[1]);miny=math.min(miny,p[2]);maxy=math.max(maxy,p[2]) end
 end
 local function patio(x,y,z,kind)
  self:add(x,y,z,'furniture_tables_low_01_18');self:add(x-1,y,z,'furniture_seating_outdoor_01_16');self:add(x+1,y,z,'furniture_seating_outdoor_01_19')
  self:add(x+1,y+1,z,'appliances_cooking_01_35');self:scene(x,y,z,kind,'furniture_tables_low_01_18')
 end
 if not self.family and self.o.Furniture>0 then patio(math.floor((minx+maxx)/2),math.floor((miny+maxy)/2),0,'cookout') end
 if not self.family and self.o.Decoration>0 then self:add(maxx,maxy,0,'location_entertainment_gallery_02_52') end
 if self.flags.RoofLounges and self.o.Furniture>0 then
  local placed=false;local z=self.levels
  for y=3,self.h-6 do if placed then break end;for x=3,self.w-6 do
   local good=true
   for dx=-1,3 do for dy=-1,3 do
    local t=self:get(x+dx,y+dy,z)
    if not self.terrace[U.key(x+dx,y+dy)] or self.reserved[U.key(x+dx,y+dy,z)] or not t or #t.stack~=1 then good=false end
   end end
   if good then
    patio(x+1,y+1,z,'roof-supper');placed=true
    if self.flags.RoofAwnings then
     for dx=0,2 do for dy=0,2 do self:add(x+dx,y+dy,z+1,'roofs_01_22') end end
     for _,dx in ipairs({0,2}) do for _,dy in ipairs({0,2}) do self:add(x+dx,y+dy,z,'fixtures_railings_01_73') end end
     self:add(x+1,y,z,'fixtures_counters_01_1')
    end
    break
   end
  end end
 end
 if self.flags.RoofGardens and self.o.Planting>0 then
  for y=3,self.h-3,3 do for x=3,self.w-3,3 do
   local t=self:get(x,y,self.levels)
   if self.terrace[U.key(x,y)] and not self.reserved[U.key(x,y,self.levels)] and t and #t.stack==1 and self.rng:chance(self.o.Planting/2) then self:add(x,y,self.levels,'vegetation_indoor_01_9') end
  end end
 end
end
function D:condition()
 local o,r=self.o,self.rng;local burned={};local burn=self.flags.BurnedBuildings;local full=burn and r:chance(o.FullyBurned)
 if burn then
  local eligible={};for i,room in ipairs(self.rooms) do if room.role~='stairwell' and room.role~='hall' then eligible[#eligible+1]=i end end
  local anchor=#eligible>0 and self.rooms[r:pick(eligible)];local v=anchor and anchor.rects[1]
  table.sort(eligible,function(a,b)
   local aa,bb=self.rooms[a],self.rooms[b];local av,bv=aa.rects[1],bb.rects[1]
   local da=math.abs(aa.z-anchor.z)*8+math.abs(av.x-v.x)+math.abs(av.y-v.y)
   local db=math.abs(bb.z-anchor.z)*8+math.abs(bv.x-v.x)+math.abs(bv.y-v.y)
   return da==db and a<b or da<db
  end)
  for j=1,(full and #eligible or math.max(1,math.floor(#eligible*o.PartialBurn/100+.5))) do if eligible[j] then burned[eligible[j]]=true end end
 end
 local kept={}
 for _,f in ipairs(self.furniture) do
  if burned[f.room] or r:chance(o.BrokenFurniture) then
   for _,p in ipairs(f.items) do
    local t=self:get(p[1],p[2],p[3]);local keep={};for _,s in ipairs(t.stack) do if s~=p[4] then keep[#keep+1]=s end end;t.stack=keep
    if o.InteriorPolish==2 then self.occupied[U.key(p[1],p[2],p[3])]=nil end
   end
  else kept[#kept+1]=f end
 end
 self.furniture=kept
 local count=#self.order
 for i=1,count do
  local t=self.order[i];local ri=self.owner[U.key(t.x,t.y,t.z)];local room=ri and self.rooms[ri];local charred=burned[ri] or full
  local keep={};local windows={};local openings=false;local north,west=false,false
  for _,s in ipairs(t.stack) do
   local p=A.props[s];if p.WindowN or p.WindowW or p.DoorWallN or p.DoorWallW then openings=true end
   north=north or p.WallN;west=west or p.WallW
   if charred and p.solidfloor then s='floors_burnt_01_0'
   elseif charred and string.sub(s,1,6)=='walls_' then
    for _,spec in ipairs({{'WallNW',2},{'DoorWallN',11},{'DoorWallW',10},{'WindowN',9},{'WindowW',8},{'WallN',1},{'WallW',0}}) do
     if p[spec[1]] then s='walls_burnt_01_'..spec[2];break end
    end
   end
   if s=='fixtures_windows_01_0' or s=='fixtures_windows_01_1' then windows[#windows+1]=s end
   keep[#keep+1]=s
  end
  t.stack=keep
  for _,s in ipairs(windows) do
   local kind=self.flags.BarricadedBuildings and r:chance(o.BarricadeCoverage) and 'boarded-window' or (charred or r:chance(o.BrokenWindows)) and 'broken-window' or nil
   if kind then self:extra({'D',t.x,t.y,t.z,kind,s,0,''}) end
  end
  if room and room.role~='hall' and room.role~='stairwell' and not charred then
   local v=room.rects[1]
   if (t.x==v.x or t.y==v.y or t.x==v.x+v.w-1 or t.y==v.y+v.h-1) and self:floorAt(t.x,t.y,t.z) and r:int(0,1199)<o.Decay then self:add(t.x,t.y,t.z,'overlay_grime_floor_01_'..r:int(0,11)) end
   if not self.reserved[U.key(t.x,t.y,t.z)] and not self.occupied[U.key(t.x,t.y,t.z)] and r:int(0,999)<o.Trash then self:add(t.x,t.y,t.z,'trash_01_'..r:int(8,12)) end
  end
  if not openings then
   if north and r:int(0,999)<o.Decay then self:add(t.x,t.y,t.z,'d_wallcracks_1_'..(9*r:int(2,7)+3+r:int(0,2))) end
   if west and r:int(0,999)<o.Decay then self:add(t.x,t.y,t.z,'d_wallcracks_1_'..(9*r:int(2,7)+r:int(0,2))) end
  end
  if i%96==0 then U.pause() end
 end
 -- Exterior vines have a ground root and stop at the first facade opening.
 for i=1,count do local t=self.order[i]
  if t.z==0 then for _,n in ipairs({true,false}) do
   local a=self.owner[U.key(t.x,t.y,0)];local b=self.owner[U.key(t.x-(n and 0 or 1),t.y-(n and 1 or 0),0)]
   if (a and not b or b and not a) and r:chance(o.Vines) then
    for z=0,math.min(self.levels,o.VineHeight)-1 do
     local q=self:get(t.x,t.y,z);local good=q and U.has(q.stack,A.props,n and 'WallN' or 'WallW')
     for _,s in ipairs(q and q.stack or {}) do local p=A.props[s];if p.WindowN or p.WindowW or p.DoorWallN or p.DoorWallW then good=false end end
     if not good then break end
     self:add(t.x,t.y,z,'f_wallvines_1_'..(24+r:int(2,3)*6+(n and 2 or 0)+r:int(0,1)))
    end
   end
  end end
  if i%128==0 then U.pause() end
 end
 -- Stories bind to actual support surfaces after complete damaged groups are removed.
 for _,f in ipairs(self.furniture) do
  local room=self.rooms[f.room];local kind=({grocery='market',convenience='market',laundry='clothes',music='musician',workshop='maker',bedroom='reader',kitchen='host'})[room.role] or self.taste
  for _,p in ipairs(f.items) do
   local prop=A.props[p[4]]
   if prop.Surface and (prop.IsTable or prop.container=='counter') and not prop.IsTableTop then
    if (room.role=='grocery' or room.role=='convenience') and f.kind=='counter' then self:add(p[1],p[2],p[3],'location_shop_accessories_01_'..({E=0,S=1,N=2,W=3})[prop.Facing or 'S']) end
    if r:int(0,3)==0 then self:scene(p[1],p[2],p[3],kind,p[4]) end
    break
   end
  end
 end
 if self.flags.Vermin then
  local added=0;local target=r:int(1,o.VerminMax)
  for _,t in ipairs(self.order) do
   local k=U.key(t.x,t.y,t.z);local room=self.owner[k] and self.rooms[self.owner[k]]
   if t.z==0 and room and room.role~='bedroom' and room.role~='stairwell' and room.role~='hall' and not self.reserved[k] and not self.occupied[k] and #t.stack==1 then
    local species=o.VerminKind==2 and 'rat' or o.VerminKind==3 and 'mouse' or r:pick({'rat','mouse'})
    self:extra({'D',t.x,t.y,0,'vermin-'..species,t.stack[1],0,''});added=added+1;if added>=target then break end
   end
  end
 end
end
function D:finishes()
 local count=#self.order
 for i=1,count do
  local t=self.order[i]
  -- Combine matching wall edges into the native corner piece.
  local a,b
  for _,s in ipairs(t.stack) do
   if string.sub(s,1,6)=='walls_' then
    local stem,num=string.match(s,'^(.-)_(%d+)$');num=tonumber(num)
    if num%16==0 then a={s,stem,num} elseif num%16==1 then b={s,stem,num-1} end
   end
  end
  if a and b and a[2]==b[2] and a[3]==b[3] and A.props[a[2]..'_'..(a[3]+2)] then
   local keep={};for _,s in ipairs(t.stack) do if s~=a[1] and s~=b[1] then keep[#keep+1]=s end end
   t.stack=keep;self:add(t.x,t.y,t.z,a[2]..'_'..(a[3]+2))
  end
  if self.o.Decoration>0 then for _,n in ipairs({true,false}) do
   local window='fixtures_windows_01_'..(n and 1 or 0);local present=false
   for _,s in ipairs(t.stack) do if s==window then present=true end end
   if present then
    local x,y=t.x,t.y;local inside=self.owner[U.key(x,y,t.z)]
    local direction=n and 'N' or 'W'
    if not inside then x=x-(n and 0 or 1);y=y-(n and 1 or 0);inside=self.owner[U.key(x,y,t.z)];direction=n and 'S' or 'E' end
    local role=inside and self.rooms[inside].role;local private=role=='bedroom' or role=='penthouse'
    if inside and (private or (t.x+t.y+self.style)%5==0) then
     local pool=A.curtains[direction][private and self.style%3~=1 and 'closed' or 'open']
     if #pool>0 then self:add(x,y,t.z,pool[(self.style+t.z)%#pool+1]) end
    end
   end
  end end
  if i%96==0 then U.pause() end
 end
end
function D:outsideRooms()
 -- Coalesce roof/deck rows into non-overlapping native outside room rectangles.
 local byZ={}
 for _,t in ipairs(self.order) do
  if t.z>0 and self:floorAt(t.x,t.y,t.z) and not self.owner[U.key(t.x,t.y,t.z)] then byZ[t.z]=true end
 end
 for z=1,self.levels+1 do if byZ[z] then
  local rects={}
  for y=0,self.h-1 do
   local start=nil
   for x=0,self.w do
    local yes=x<self.w and self:floorAt(x,y,z) and not self.owner[U.key(x,y,z)]
    if yes and not start then start=x end
    if not yes and start then rects[#rects+1]=U.rect(start,y,x-start,1);start=nil end
   end
  end
  self.rooms[#self.rooms+1]={name='emptyoutside',z=z,rects=rects}
 end end
end
function D.new(o,seed,width,depth,face,cottage)
 local w,h=width+4,depth+4;if face=='E' or face=='W' then w,h=h,w end
 local self=setmetatable(P.new(0,0,w,h),D)
 self.o=o;self.rng=U.rng(seed);self.style=self.rng:int(1,100000);self.width=width;self.depth=depth;self.facing=face;self.cottage=cottage
 self.rooms={};self.owner={};self.reserved={};self.occupied={};self.furniture={};self.doors={};self.stairs={};self.balconies={};self.balconyDoors={};self.smallCounts={}
 self.storeys=cottage and 1 or self.rng:int(o.FloorsMin,o.FloorsMax);self.levels=self.storeys*(cottage and 1 or o.StoreyHeight)
 self.flags={};for _,k in ipairs({'Balconies','FireEscapes','Penthouses','RoofLounges','RoofGardens','RoofAwnings','BarricadedBuildings','BurnedBuildings','Vermin'}) do self.flags[k]=self.rng:chance(o[k]) end
 self.escape=not cottage and self.levels>=5 and self.flags.FireEscapes
 self.outer=self:wallPalette(o.Exterior,false);self.inner=self:wallPalette(o.Interior,true)
 self.taste=self.rng:pick({'gardener','musician','maker','reader','host','collector'})
 if o.preferredTaste then self.taste=o.preferredTaste end
 self:layout();self:rotate();self:construct();self:roof()
 if self.family then require('AIGTown/Families').deck(self) end
 if (o.Additions or 0)>0 then require('AIGTown/Architecture').addition(self) end
 if o.Architecture==2 then require('AIGTown/Architecture').entrances(self) end
 self:decorate();self:outdoors();self:condition();self:activities();self:finishes();self:outsideRooms()
 if o.InteriorPolish==2 then require('AIGTown/Interiors').details(self) end
 if o.AccessCheck==2 then self.accessError=(o.RepairAccess==2 and require('AIGTown/Repair') or require('AIGTown/Access')).building(self) end
 return self
end
return D
