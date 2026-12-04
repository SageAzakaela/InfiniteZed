local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
local V=require 'AIGTown/Access'
local R={}
local function movable(s)
 return string.sub(s,1,8)=='fencing_' or s=='vegetation_ornamental_01_4' or s=='vegetation_ornamental_01_5' or (A.props[s] and A.props[s].tree)
end
local function fence(s) return string.sub(s,1,8)=='fencing_' or s=='vegetation_ornamental_01_4' or s=='vegetation_ornamental_01_5' end
function R.crossing(p,x,y)
 local t=p:get(x,y,0);if not t then return false end
 local keep={};local n,w,changed=false,false,false
 for _,s in ipairs(t.stack) do local a=A.props[s]
  if fence(s) then n=n or a.collideN or a.WallN or a.WallNTrans;w=w or a.collideW or a.WallW or a.WallWTrans;changed=true
  elseif a.tree then changed=true else keep[#keep+1]=s end
 end
 if changed then
  t.stack=keep
  if n then p:add(x,y,0,'fixtures_doors_fences_01_1') end
  if w then p:add(x,y,0,'fixtures_doors_fences_01_0') end
  p.blocked[U.key(x,y)]=nil;p.gates=p.gates or {};p.gates[U.key(x,y)]=true
  p.features.repairs=(p.features.repairs or 0)+1
 end
 return changed
end
function R.route(g,p,entry)
 -- Search only bare outdoor ground or native vegetation/fence crossings.
 local queue={{entry.x,entry.y}};local at=1;local start=U.key(entry.x,entry.y);local prev={[start]=false};local found
 while at<=#queue do local a=queue[at];at=at+1;local key=U.key(a[1],a[2])
  if p.paths[key] then found=a;break end
  for _,d in ipairs({{0,-1},{-1,0},{0,1},{1,0}}) do
   local x,y=a[1]+d[1],a[2]+d[2];local k=U.key(x,y);local t=p:get(x,y,0)
   if t and prev[k]==nil and k~=start then
    local clear=true;local removable=false
    for _,s in ipairs(t.stack) do if not A.props[s].solidfloor then if not movable(s) then clear=false else removable=true end end end
    if clear and (not p.blocked[k] or removable) then prev[k]=a;queue[#queue+1]={x,y} end
   end
  end
  if at%192==0 then U.pause() end
 end
 if not found then return false end
 while found do R.crossing(p,found[1],found[2]);found=prev[U.key(found[1],found[2])] end
 return true
end
function R.block(p)
 local problem=V.block(p);if not problem then return end
 local spots={};for k in pairs(p.accessPaths or {}) do local x,y=string.match(k,'^(%d+)_(%d+)_');spots[#spots+1]={tonumber(x),tonumber(y)} end
 for _,e in ipairs(p.entries) do spots[#spots+1]={e.x,e.y} end
 table.sort(spots,function(a,b)return a[2]==b[2] and a[1]<b[1] or a[2]<b[2]end)
 for _,s in ipairs(spots) do R.crossing(p,s[1],s[2]) end
 return V.block(p)
end
local function strip(b,f)
 for _,q in ipairs(f.items) do
  local t=b:get(q[1],q[2],q[3]);local keep={};for _,s in ipairs(t.stack) do if s~=q[4] then keep[#keep+1]=s end end;t.stack=keep
  b.occupied[U.key(q[1],q[2],q[3])]=nil
 end
end
function R.building(b)
 local problem=V.building(b);if not problem then return end
 local critical=U.copy(b.reserved)
 for _,d in ipairs(b.doors) do for _,q in ipairs({{d[1],d[2]},{d[1]-(d[4] and 0 or 1),d[2]-(d[4] and 1 or 0)}}) do critical[U.key(q[1],q[2],d[3])]=true end
  local t=b:get(d[1],d[2],d[3]);local frame,door=false,false
  for _,s in ipairs(t and t.stack or {}) do local a=A.props[s];frame=frame or (d[4] and a.DoorWallN or not d[4] and a.DoorWallW);door=door or (d[4] and a.doorN or not d[4] and a.doorW) end
  if frame and not door then b:add(d[1],d[2],d[3],A.doors[b.style%#A.doors+1][d[4] and 2 or 1]);b.features.repairs=(b.features.repairs or 0)+1 end
 end
 for _,s in ipairs(b.stairs) do for _,q in ipairs({{s[1],s[2]+3,s[3]},{s[1],s[2]+2,s[3]},{s[1],s[2]+1,s[3]},{s[1],s[2],s[3]},{s[1],s[2]-1,s[3]+1}}) do critical[U.key(q[1],q[2],q[3])]=true end end
 local furniture=U.copy(b.furniture);local attempts=0
 for index,f in ipairs(furniture) do
  local blocked=false
  for _,q in ipairs(f.items) do local a=A.props[q[4]];if critical[U.key(q[1],q[2],q[3])] and (a.solid or a.solidtrans) then blocked=true end end
  if blocked and attempts<8 then
   attempts=attempts+1;strip(b,f);local moved=false
   for radius=1,4 do if moved then break end
    for _,d in ipairs({{radius,0},{-radius,0},{0,radius},{0,-radius}}) do
     local items,clear={},{}
     for _,q in ipairs(f.items) do items[#items+1]={q[1]+d[1],q[2]+d[2],q[3],q[4]} end
     for _,q in ipairs(f.clear or {}) do clear[#clear+1]={q[1]+d[1],q[2]+d[2],q[3]} end
     if (b.o.InteriorPolish~=2 or require('AIGTown/Interiors').canRelocate(b,f,d[1],d[2])) and b:place(f.room,items,clear,f.kind) then
      if f.wall then local wall=U.copy(f.wall);wall.x=wall.x+d[1];wall.y=wall.y+d[2];b.furniture[#b.furniture].wall=wall end
      moved=true;break
     end
    end
   end
   -- Whole assemblies and their loose-item scenes move together or are omitted.
   for i=#b.extras,1,-1 do local e=b.extras[i]
    if e[1]=='D' and require('AIGTown/StoryLoot').profiles[e[5]] then
     for _,q in ipairs(f.items) do if e[2]==q[1] and e[3]==q[2] and e[4]==q[3] then table.remove(b.extras,i);break end end
    end
   end
   b.furniture[index].removed=true;b.features.repairs=(b.features.repairs or 0)+1
  end
 end
 local kept={};for _,f in ipairs(b.furniture) do if not f.removed then kept[#kept+1]=f end end;b.furniture=kept
 return V.building(b)
end
return R
