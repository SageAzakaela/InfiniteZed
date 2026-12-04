local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
local V={}
local directions={{0,-1},{1,0},{0,1},{-1,0}}
-- Doors count as openable; windows and climbable fences are not public routes.
function V.graph(p,groundOnly)
 local nodes={};local function node(x,y,z)
  local k=U.key(x,y,z);local q=nodes[k]
  if not q then q={x=x,y=y,z=z,key=k};nodes[k]=q end
  return q
 end
 for y=0,p.h-1 do for x=0,p.w-1 do node(x,y,0).floor=true end;U.pause() end
 for i,t in ipairs(p.order) do if not groundOnly or t.z==0 then
  local q=node(t.x,t.y,t.z);local dn,dw=false,false
  for _,s in ipairs(t.stack) do local f=A.props[s] or {}
   q.floor=q.floor or f.solidfloor
   q.solid=q.solid or ((f.solid or f.solidtrans or f.tree) and not f.doorN and not f.doorW)
   q.n=q.n or f.collideN or f.WallN or f.WallNW or f.WindowN or f.DoorWallN
   q.w=q.w or f.collideW or f.WallW or f.WallNW or f.WindowW or f.DoorWallW
   dn=dn or f.doorN;dw=dw or f.doorW
   if f.stairsTN then q.stair='top' elseif f.stairsMN or f.stairsBN then q.stair='step' end
  end
  if dn then q.n=false end;if dw then q.w=false end
  if q.stair then q.floor=true;q.solid=false end
 end;if i%192==0 then U.pause() end end
 local checked=0
 if not groundOnly then for _,q in pairs(nodes) do if q.stair=='top' then
  local landing=nodes[U.key(q.x,q.y-1,q.z+1)]
  if landing then q.link=landing;landing.link=q end
 end;checked=checked+1;if checked%192==0 then U.pause() end end end
 return nodes
end
local function pass(a,b)
 if not b or not b.floor or b.solid then return false end
 if a.z~=b.z then return a.link==b end
 if a.x==b.x then
  if b.y<a.y and a.n or b.y>a.y and b.n then return false end
  if b.y<a.y and a.stair=='top' or b.y>a.y and b.stair=='top' then return false end
 else
  if a.stair or b.stair then return false end
  if b.x<a.x and a.w or b.x>a.x and b.w then return false end
 end
 return true
end
function V.flood(nodes,starts)
 local seen,queue={},{}
 local function add(q)
  if q and q.floor and not q.solid and not seen[q.key] then seen[q.key]=true;queue[#queue+1]=q end
 end
 for _,p in ipairs(starts) do add(nodes[U.key(p.x,p.y,p.z or 0)]) end
 local at=1
 while at<=#queue do local a=queue[at];at=at+1
  for _,d in ipairs(directions) do local b=nodes[U.key(a.x+d[1],a.y+d[2],a.z)];if pass(a,b) then add(b) end end
  if a.link and pass(a,a.link) then add(a.link) end
  if at%192==0 then U.pause() end
 end
 return seen
end
function V.building(b)
 local nodes=V.graph(b);local seen=V.flood(nodes,b.entries)
 for _,r in ipairs(b.rooms) do if r.role then
  local reached=false
  for _,v in ipairs(r.rects) do for y=v.y,v.y+v.h-1 do for x=v.x,v.x+v.w-1 do if seen[U.key(x,y,r.z)] then reached=true end end end end
  if not reached then return 'Access check: '..r.role..' on level '..r.z..' cannot reach an entrance' end
 end end
 for _,d in ipairs(b.doors) do
  local tile=b:get(d[1],d[2],d[3])
  if not tile or not U.has(tile.stack,A.props,d[4] and 'doorN' or 'doorW') then
   return 'Access check: planned doorway is missing its door at '..d[1]..', '..d[2]..', level '..d[3]
  end
  if not (seen[U.key(d[1],d[2],d[3])] and seen[U.key(d[1]-(d[4] and 0 or 1),d[2]-(d[4] and 1 or 0),d[3])]) then
   return 'Access check: doorway blocked at '..d[1]..', '..d[2]..', level '..d[3] end
 end
 for _,s in ipairs(b.stairs) do for _,v in ipairs({{s[1],s[2]+3,s[3]},{s[1],s[2]+2,s[3]},{s[1],s[2]+1,s[3]},{s[1],s[2],s[3]},{s[1],s[2]-1,s[3]+1}}) do
  if not seen[U.key(v[1],v[2],v[3])] then return 'Access check: staircase or landing blocked on level '..v[3] end
 end end
 if b.o and b.o.InteriorPolish==2 then for _,f in ipairs(b.furniture) do for _,q in ipairs(f.clear or {}) do
  if not seen[U.key(q[1],q[2],q[3])] then return 'Access check: '..f.kind..' cannot be used on level '..q[3] end
 end end end
 b.accessChecked=true
end
function V.block(p)
 local nodes=V.graph(p,true)
 local seen=V.flood(nodes,{{x=0,y=0}})
 for _,e in ipairs(p.entries) do
  if not seen[U.key(e.x,e.y)] then return 'Access check: entrance or alley at '..(p.x+e.x)..', '..(p.y+e.y)..' cannot reach the street' end
 end
 for _,e in ipairs(p.accessTargets or {}) do
  if not seen[U.key(e.x,e.y,e.z)] then return 'Access check: shared room or farm gate cannot be reached at '..(p.x+e.x)..', '..(p.y+e.y) end
 end
 -- Paved patios also hold legitimate tables and seating. Require the actual
 -- connecting paths, rather than treating every paved tile as a walkway.
 for k in pairs(p.accessPaths or {}) do if not seen[k] then return 'Access check: a finished public path is blocked at '..k end end
 p.accessChecked=true
end
return V
