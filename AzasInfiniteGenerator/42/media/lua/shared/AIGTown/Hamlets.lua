local U=require 'AIGTown/Util'
local P=require 'AIGTown/Plan'
local D=require 'AIGTown/Building'
local N=require 'AIGTown/Neighborhood'
local H={}
function H.build(g,q)
 g.baseOptions=g.baseOptions or g.o;g.o=N.forBlock(g.baseOptions,q.x,q.y)
 local o=g.o;local seed=U.hash(o.Seed,q.x,q.y,9731);g.rng=U.rng(seed)
 local p=P.new(q.x,q.y,q.w,q.h);p.identity='lua13';p.kind='hamlet';p.neighborhood=o.theme and o.theme.name
 local road,clear,centres={},{},{}
 for y=0,p.h-1 do for x=0,p.w-1 do
  local k=U.key(x,y);road[k]=AzasInfiniteGenerator.connectorAt(q.x+x,q.y+y,0)
  clear[k]=AzasInfiniteGenerator.connectorAt(q.x+x,q.y+y,4)
  p:put(x,y,0,{road[k] and g.road or clear[k] and g.walk or 'floors_exterior_natural_01_0'})
  if road[k] or clear[k] then p.paths[k]=true end
  if road[k] and x%2==0 and y%2==0 then centres[#centres+1]={x,y} end
 end;U.pause() end
 if #centres==0 then return nil,'Hamlet skipped: no connecting road crosses the reserved site' end
 local candidates={};for y=8,p.h-8,8 do for x=8,p.w-8,8 do candidates[#candidates+1]={x,y} end end;g.rng:shuffle(candidates)
 local occupied={};local target=o.HamletHomes or 4
 local function free(x,y,w,h)
  if x<4 or y<4 or x+w>p.w-4 or y+h>p.h-4 then return false end
  for yy=y-2,y+h+1 do for xx=x-2,x+w+1 do if clear[U.key(xx,yy)] or occupied[U.key(xx,yy)] then return false end end end
  return true
 end
 for index,c in ipairs(candidates) do
  if #p.buildings>=target then break end
  local nearest,dist
  for _,r in ipairs(centres) do local d=(r[1]-c[1])^2+(r[2]-c[2])^2;if not dist or d<dist then nearest=r;dist=d end end
  local dx,dy=nearest[1]-c[1],nearest[2]-c[2]
  local face=math.abs(dx)>math.abs(dy) and (dx>0 and 'E' or 'W') or (dy>0 and 'S' or 'N')
  local width=g.rng:int(o.WidthMin,o.WidthMax);local depth=g.rng:int(o.DepthMin,o.DepthMax)
  local w,h=width+4,depth+4;if face=='E' or face=='W' then w,h=h,w end
  local x,y=c[1]-math.floor(w/2),c[2]-math.floor(h/2)
  if free(x,y,w,h) then
   local settings=N.forBuilding(o,U.hash(seed,index,0,9733))
   local b=D.new(settings,U.hash(seed,index,0,9735),width,depth,face,false)
   if not b.accessError then
    p:stamp(b,x,y)
    for yy=y-3,y+h+2 do for xx=x-3,x+w+2 do occupied[U.key(xx,yy)]=true end end
   end
  end
  U.pause()
 end
 if #p.buildings==0 then return nil,'Hamlet skipped: requested buildings do not fit beside this road' end
 -- One small shared pavilion where it fits; houses retain generous planted gaps.
 for _,c in ipairs(candidates) do if g:gazebo(p,c[1],c[2]) then break end end
 for _,e in ipairs(p.entries) do
  if not g:route(p,e) then return nil,'Hamlet skipped: an entrance cannot reach the connecting road' end
  U.pause()
 end
 for y=2,p.h-2,math.floor(p.h/2) do for x=2,p.w-2,math.floor(p.w/2) do
  p.parcels[#p.parcels+1]={x=x,y=y,w=math.min(math.floor(p.w/2)-2,p.w-2-x),h=math.min(math.floor(p.h/2)-2,p.h-2-y),court=true,park=true}
 end end
 g:landscape(p)
 if o.AccessCheck==2 then local problem=require('AIGTown/Access').block(p);if problem then return nil,problem end end
 p.features.hamletHomes=#p.buildings
 require('AIGTown/LocalStories').connect(p,o)
 return p:finish()
end
return H
