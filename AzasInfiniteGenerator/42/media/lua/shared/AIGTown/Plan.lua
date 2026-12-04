local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
-- Native wire variants have no collision flags. Register before cached plans
-- are read as well as before the first utility span is generated.
for _,s in ipairs({'electricity_pylon_163','electricity_pylon_165'}) do A.props[s]=A.props[s] or {} end
local P={};P.__index=P
function P.new(x,y,w,h)
 return setmetatable({x=x,y=y,w=w,h=h,tiles={},order={},buildings={},extras={},chunks={},sprites={},palette={},blocked={},paths={},entries={},parcels={},trees={},features={}},P)
end
function P:get(x,y,z) return self.tiles[U.key(x,y,z)] end
function P:put(x,y,z,stack)
 assert(x>=0 and y>=0 and x<self.w and y<self.h and z>=0 and z<=31,'Plan exceeds block or height bounds')
 local k=U.key(x,y,z);local t=self.tiles[k]
 if not t then t={x=x,y=y,z=z,stack={}};self.tiles[k]=t;self.order[#self.order+1]=t end
 t.stack=stack;return t
end
function P:add(x,y,z,s)
 assert(A.props[s],'Unknown native tile: '..tostring(s))
 local t=self:get(x,y,z) or self:put(x,y,z,{})
 for _,old in ipairs(t.stack) do if old==s then return end end
 t.stack[#t.stack+1]=s
end
function P:extra(a) self.extras[#self.extras+1]=a end
function P:stamp(b,x,y)
 if b.accessError then self.accessError=b.accessError;return end
 if b.addition then self.features.additions=(self.features.additions or 0)+1 end
 if b.features and b.features.repairs then self.features.repairs=(self.features.repairs or 0)+b.features.repairs end
 for _,t in ipairs(b.order) do
  local q=self:get(x+t.x,y+t.y,t.z)
  -- Ground outside the house stays lawn unless this design explicitly paves it.
  if U.has(t.stack,A.props,'solidfloor') or t.z>0 then self:put(x+t.x,y+t.y,t.z,U.copy(t.stack))
  else for _,s in ipairs(t.stack) do self:add(x+t.x,y+t.y,t.z,s) end end
  if t.z==0 and (b.owner[U.key(t.x,t.y,0)] or #t.stack>1) then self.blocked[U.key(x+t.x,y+t.y)]=true end
 end
 local rooms={}
 for _,r in ipairs(b.rooms) do
  local rr={name=r.name,z=r.z,rects={}}
  for _,v in ipairs(r.rects) do rr.rects[#rr.rects+1]=U.rect(self.x+x+v.x,self.y+y+v.y,v.w,v.h) end
  rooms[#rooms+1]=rr
 end
 self.buildings[#self.buildings+1]={rooms=rooms,family=b.family,familyFallback=b.familyFallback}
 if b.family then self.features.families=self.features.families or {};self.features.families[b.family]=(self.features.families[b.family] or 0)+1 end
 for _,e in ipairs(b.extras) do local a=U.copy(e);a[2]=a[2]+x;a[3]=a[3]+y;self:extra(a) end
 for _,e in ipairs(b.entries) do self.entries[#self.entries+1]={x=x+e.x,y=y+e.y} end
 U.pause()
end
function P:finish()
 -- Keep only palette indices and per-chunk payloads in the resident cache.
 for i,t in ipairs(self.order) do
  local stack={}
  for _,s in ipairs(t.stack) do
   assert(A.props[s],'Unknown native tile: '..tostring(s))
   local id=self.palette[s]
   if not id then id=#self.sprites+1;self.palette[s]=id;self.sprites[id]=s end
   stack[#stack+1]=id
  end
  local wx,wy=self.x+t.x,self.y+t.y;local k=U.chunk(wx,wy)
  self.chunks[k]=self.chunks[k] or {tiles={},extras={}}
  local c=self.chunks[k];c.tiles[#c.tiles+1]={x=wx,y=wy,z=t.z,stack=stack}
  if i%96==0 then U.pause() end
 end
 for _,a in ipairs(self.extras) do
  a[2]=a[2]+self.x;a[3]=a[3]+self.y
  local k=U.chunk(a[2],a[3]);local c=assert(self.chunks[k],'Extra has no generated square')
  c.extras[#c.extras+1]=a
 end
 self.utilityClearance=nil;self.utilitySpans=nil;self.tiles=nil;self.order=nil;self.extras=nil;self.palette=nil;self.blocked=nil;self.paths=nil;self.accessPaths=nil;self.accessTargets=nil;self.gates=nil;self.entries=nil;self.parcels=nil;self.trees=nil
 return self
end
return P
