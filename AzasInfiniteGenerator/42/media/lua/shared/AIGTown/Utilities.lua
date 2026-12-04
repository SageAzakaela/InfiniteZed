local U=require 'AIGTown/Util'
local M={}
-- These lower wire variants meet the cap of a single native post at z=0.
-- The old upper variants sit roughly half a storey above that cap.
function M.build(g,p)
 local edge=g.o.RoadWidth+g.o.SidewalkWidth
 local used={};p.utilitySpans={};p.utilityClearance={}
 local function clear(x,y)
  for dy=-1,1 do for dx=-1,1 do
   local xx,yy=x+dx,y+dy;local t=p:get(xx,yy,0)
   if not t or #t.stack~=1 or p.blocked[U.key(xx,yy)] then return false end
   for z=1,2 do local a=p:get(xx,yy,z);if a and #a.stack>0 then return false end end
  end end
  return true
 end
 for axis=1,2 do
  local length=axis==1 and p.w or p.h
  local function xy(t) return axis==1 and t or edge,axis==1 and edge or t end
  local previous
  for t=edge+5,length-g.o.SidewalkWidth-3,20 do
   local candidate
   for _,d in ipairs({0,-1,1,-2,2,-3,3}) do
    local at=t+d;local x,y=xy(at)
    if at>edge+1 and at<length-2 and g:lawn(p,x,y) and clear(x,y) then candidate=at;break end
   end
   if candidate and previous and candidate-previous>=10 and candidate-previous<=26 then
    local good=true
    for at=previous,candidate do local x,y=xy(at);if not clear(x,y) then good=false;break end end
    if good then
     local span={axis=axis,from=previous,to=candidate,edge=edge};p.utilitySpans[#p.utilitySpans+1]=span
    end
   end
   previous=candidate
  end
 end
 -- Decide complete runs first. Failed spans produce neither loose wire nor posts.
 for _,span in ipairs(p.utilitySpans) do
  local function xy(t) return span.axis==1 and t or edge,span.axis==1 and edge or t end
  for _,at in ipairs({span.from,span.to}) do local x,y=xy(at);local k=U.key(x,y)
   if not used[k] then p:add(x,y,0,'lighting_outdoor_01_16');p.blocked[k]=true;used[k]=true;p.features.utilityPosts=(p.features.utilityPosts or 0)+1 end
  end
  for at=span.from,span.to do local x,y=xy(at)
   p:add(x,y,1,span.axis==1 and 'electricity_pylon_165' or 'electricity_pylon_163')
   for dy=-1,1 do for dx=-1,1 do p.utilityClearance[U.key(x+dx,y+dy)]=true end end
  end
 end
 p.features.utilitySpans=#p.utilitySpans
end
return M
