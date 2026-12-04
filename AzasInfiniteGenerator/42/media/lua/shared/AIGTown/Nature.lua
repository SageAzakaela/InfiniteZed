local U=require 'AIGTown/Util'
local N={}
function N.build(g,p,kind)
 local o=g.o;local phase=U.hash(o.Seed,p.x,p.y,1771)%628/100;local edge=o.RoadWidth+o.SidewalkWidth+4
 local cy=math.floor(p.h*.52);local trail={};local water={}
 -- Paired curves share their bend; paths follow the stream or lake margin.
 for y=edge,p.h-edge-1 do
  local stream=math.floor(p.w*.48+math.sin(y/17+phase)*p.w*.08+math.sin(y/7+phase)*2)
  local tx=math.min(p.w-edge-4,stream+7)
  trail[y]=tx
  for dx=-1,1 do water[U.key(stream+dx,y)]=true end
 end
 if kind=='lake' then
  for y=edge,p.h-edge-1 do for x=edge,p.w-edge-1 do
   local nx=(x-p.w*.34)/(p.w*.20);local ny=(y-p.h*.52)/(p.h*.32)
   if nx*nx+ny*ny<1+.13*math.sin(y/5+phase) then water[U.key(x,y)]=true end
  end end
 end
 local walk={}
 for y=0,p.h-1 do
  local tx=trail[math.max(edge,math.min(p.h-edge-1,y))]
  local old=trail[math.max(edge,math.min(p.h-edge-1,y-1))]
  for x=math.min(tx,old),math.max(tx,old)+1 do walk[U.key(x,y)]=true end
 end
 for x=0,p.w-1 do for y=cy,cy+1 do walk[U.key(x,y)]=true end end
 for y=0,p.h-1 do for x=0,p.w-1 do local k=U.key(x,y)
  if g:lawn(p,x,y) then
   if walk[k] then
    p:put(x,y,0,{water[k] and 'floors_interior_tilesandwood_01_40' or 'floors_exterior_natural_01_16'});p.paths[k]=true
    p.accessPaths=p.accessPaths or {};p.accessPaths[k]=true
   elseif water[k] then p:put(x,y,0,{'blends_natural_02_0'})
   else
    local n=U.hash(o.Seed,p.x+x,p.y+y,1777);local near=math.abs(y-cy)<=4 or math.abs(x-(trail[y] or -20))<=4
    local patch=U.hash(o.Seed,math.floor((p.x+x)/9),math.floor((p.y+y)/9),1783)
    if not near and kind~='meadow' and x%4==n%2 and y%4==math.floor(n/2)%2 and n%180<o.Trees then
     p:add(x,y,0,({'e_virginiapine_1_3','e_canadianhemlock_1_3','e_americanholly_1_3'})[patch%3+1])
    elseif patch%100<18 and n%1000<o.Planting then p:add(x,y,0,'vegetation_ornamental_01_'..(16+patch%3))
    elseif n%100<o.Overgrowth then p:add(x,y,0,'e_newgrass_1_'..(8+n%6)) end
   end
  end
 end;U.pause() end
 local tx=trail[cy];local gx=math.min(p.w-edge-6,tx+3);local gy=cy+4
 -- Keep a connected clearing with seating on the landward side.
 for y=gy-1,gy+5 do for x=gx-1,gx+5 do if g:lawn(p,x,y) then g:pave(p,x,y,1,1,g.walk) end end end
 for y=cy,gy+4 do g:pave(p,gx,y,2,1,g.walk) end
 local seat=p:get(gx+3,gy+2,0)
 if o.Furniture>0 and seat and #seat.stack==1 and seat.stack[1]~='blends_natural_02_0' then p:add(gx+3,gy+2,0,'furniture_seating_outdoor_01_16') end
 p.entries[#p.entries+1]={x=trail[edge],y=edge}
 p.entries[#p.entries+1]={x=edge,y=cy}
 p.features.natureTrails=1;p.features.footbridge=1
end
return N
