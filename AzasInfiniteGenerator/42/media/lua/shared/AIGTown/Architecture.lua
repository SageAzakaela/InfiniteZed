local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
for s,p in pairs(require 'AIGTown/RoofTiles') do A.props[s]=A.props[s] or p end
local H={}
-- Same complete 30-degree roof bands as the authored-building Java generator.
function H.gable(p,x,y,w,h,z)
 local ns=w<=h;local span=ns and w or h;local length=ns and h or w
 local bands=math.ceil(span/11);local offset=0
 for band=1,bands do
  local width=math.floor(span/bands)+(band<=span%bands and 1 or 0)
  for i=0,width-1 do
   local distance=math.min(i,width-1-i);local peak=width%2==1 and i==math.floor(width/2);local first=i<width/2
   local tile=peak and (ns and 109-distance or 96+distance) or (ns and (first and 16+distance or 13-distance) or (first and 29-distance or distance))
   local cap=peak and (ns and 40+distance or 32+distance) or (ns and (first and 16+distance or 29-distance) or (first and 13-distance or distance))
   -- The far gable wall belongs behind the slope on the same square.
   for _,last in ipairs({0,length}) do p:add(x+(ns and offset+i or last),y+(ns and last or offset+i),z,'walls_exterior_roofs_30_06_'..cap) end
   for j=0,length-1 do
    local xx,yy=x+(ns and offset+i or j),y+(ns and j or offset+i)
    p:add(xx,yy,z,'roofs_01_22');p:add(xx,yy,z,'roofs_30_01_'..tile)
   end
  end
  offset=offset+width
 end
end
function H.addition(b)
 local o=b.o
 if b.cottage or (o.Additions or 0)==0 or not o.AdditionLimitW or b.w+7>o.AdditionLimitW then return end
 if not U.rng(U.hash(b.style,0,0,1711)):chance(o.Additions) then return end
 -- Keep tall-building escape/deck assemblies intact. The wing occupies spare lot space.
 if b.escape or b.flags.Balconies then return end
 local x=b.w-2;local choices={};local height=6
 for y=2,b.h-height-2 do
  local free=true;local contact=false
  for yy=y,y+height-1 do
   local ri=b.owner[U.key(x-1,yy,0)]
   if yy>y and yy<y+height-1 and ri and b.rooms[ri].role~='stairwell' then contact=true end
   for xx=x+1,x+6 do local t=b:get(xx,yy,1);if t and #t.stack>0 then free=false end end
  end
  if free and contact then choices[#choices+1]=y end
 end
 if #choices==0 then return end
 local y=choices[U.hash(b.style,1,0,1713)%#choices+1]
 b.w=b.w+7
 local role=o.preferredShop
 if b.purpose then role=b.purpose=='home' and 'livingroom' or 'storage' end
 if role~='workshop' and role~='music' and role~='homeoffice' and role~='storage' then role='livingroom' end
 local oldDoors=#b.doors
 local ri=b:box(role,U.rect(x,y,6,height),0)
 local doors={};for i,d in ipairs(b.doors) do
  if i>oldDoors or not (d[3]==0 and d[1]==x and not d[4] and d[2]>=y and d[2]<y+height) then doors[#doors+1]=d end
 end;b.doors=doors
 local entries={};for _,e in ipairs(b.entries) do if not b.owner[U.key(e.x,e.y,0)] then entries[#entries+1]=e end end;b.entries=entries
 b.addition={x=x,y=y,w=6,h=height,room=ri,shape=(y==2 or y+height>=b.h-3) and 'L' or 'T'}
 if o.Architecture==2 then H.gable(b,x,y,6,height,1) end
end
function H.entrances(b)
 if b.o.Architecture~=2 then return end
 local pair=A.doors[b.style%#A.doors+1];local count=0
 for _,d in ipairs(b.doors) do if d[3]==0 then
  local x,y,n=d[1],d[2],d[4];local inside=b.owner[U.key(x,y,0)]
  local other=b.owner[U.key(x-(n and 0 or 1),y-(n and 1 or 0),0)]
  if not inside or not other then
   local t=b:get(x,y,0);local keep={}
   for _,s in ipairs(t.stack) do local p=A.props[s];if not (n and p.doorN or not n and p.doorW) then keep[#keep+1]=s end end
   t.stack=keep;b:add(x,y,0,pair[n and 2 or 1])
   local ox=x-(inside and not other and not n and 1 or 0);local oy=y-(inside and not other and n and 1 or 0)
   if ox>=0 and oy>=0 and ox<b.w and oy<b.h and not b:floorAt(ox,oy,1) then
    -- Wall-mounted canopy, one tile deep; no posts in the doorway.
    b:add(ox,oy,1,'roofs_01_22');count=count+1
   end
  end
 end end
 b.canopies=count
end
return H
