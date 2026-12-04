local U=require 'AIGTown/Util'
local A=require 'AIGTown/Assets'
local P=require 'AIGTown/Plan'
local D=require 'AIGTown/Building'
local C=require 'AIGTown/Config'
local N=require 'AIGTown/Neighborhood'
local G={};G.__index=G
local grass='floors_exterior_natural_01_0'
local trees={};for _,family in ipairs({'e_americanholly_1','e_canadianhemlock_1','e_virginiapine_1'}) do for n=1,3 do trees[#trees+1]=family..'_'..n end end
local flowers={'vegetation_ornamental_01_16','vegetation_ornamental_01_17','vegetation_ornamental_01_18'}
local bushes={'vegetation_ornamental_01_8','vegetation_ornamental_01_9','vegetation_ornamental_01_12','vegetation_ornamental_01_13'}
local crops={'Carrots','Cabbages','Broccoli','Potatoes','Tomato','Corn','Lettuce','Onion'}
local function squareID(x,y,w) return y*w+x+1 end
function G:grids(w,h)
 local o=self.o;local out={};local spanx=w-o.RoadWidth-2*o.SidewalkWidth;local spany=h-o.RoadWidth-2*o.SidewalkWidth
 for nx=1,12 do for ny=1,12 do if nx*ny>=o.LotsMin and nx*ny<=o.LotsMax then
  local pw,ph=math.floor(spanx/nx),math.floor(spany/ny)
  if (pw>=o.WidthMin+10 and ph>=o.DepthMin+10) or (ph>=o.WidthMin+10 and pw>=o.DepthMin+10) then out[#out+1]={nx,ny} end
 end end end
 return out
end
function G:parcels(p,grid)
 local o,r=self.o,self.rng;local nx,ny=grid[1],grid[2]
 local edge=o.RoadWidth+o.SidewalkWidth
 local sx,sy=p.w-o.RoadWidth-2*o.SidewalkWidth,p.h-o.RoadWidth-2*o.SidewalkWidth
 local minx,miny=o.WidthMin+10,o.DepthMin+10
 if math.floor(sx/nx)<minx or math.floor(sy/ny)<miny then minx,miny=miny,minx end
 local variation=(o.ParcelVariation or 0)/100
 local function cuts(total,count,minimum)
  local out={0}
  for i=1,count-1 do
   local equal=math.floor(total*i/count)
   local jitter=variation>0 and r:int(-math.floor(total/count*variation*.35),math.floor(total/count*variation*.35)) or 0
   out[#out+1]=math.max(out[#out]+minimum,math.min(total-(count-i)*minimum,equal+jitter))
  end
  out[#out+1]=total;return out
 end
 local ys=cuts(sy,ny,miny);local out={}
 for row=1,ny do
  -- Each row has independent frontage widths instead of a repeated lot grid.
  local xs=cuts(sx,nx,minx)
  for col=1,nx do out[#out+1]=U.rect(edge+xs[col],edge+ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]) end
 end
 return out
end
function G.new(o)
 local self=setmetatable({o=o,axes={{},{}},patterns={},districts={}},G)
 local function visit(total,seq,start)
  if total==256 then
   -- Every possible pair of widths must support the requested lot count.
   local good=true;for _,w in ipairs(seq) do for _,h in ipairs(seq) do if #self:grids(w,h)==0 then good=false end end end
   if good then self.patterns[#self.patterns+1]=U.copy(seq) end;return
  end
  for n=start,o.BlockMax,8 do if total+n<=256 then seq[#seq+1]=n;visit(total+n,seq,n);seq[#seq]=nil end end
 end
 visit(0,{},o.BlockMin)
 assert(#self.patterns>0,'These blocks cannot fit the requested houses and lots. Increase block size, reduce lot count, or shrink houses.')
 -- Check cross-pattern sizes too, because X and Y partitions are independent.
 local widths={};for _,p in ipairs(self.patterns) do for _,w in ipairs(p) do widths[w]=true end end
 for w in pairs(widths) do for h in pairs(widths) do assert(#self:grids(w,h)>0,'This block range creates a narrow block that cannot fit these houses. Increase the block minimum.') end end
 if o.SettlementStyle==2 then
  for width=o.WidthMin,o.WidthMax do for depth=o.DepthMin,o.DepthMax do
   assert(require('AIGTown/Domestic').plan(width,depth,o),'Separate building '..width..'x'..depth..' cannot fit these room sizes. Increase its width/depth or adjust the private room size range.')
  end end
 else
 local mid=math.floor((o.WidthMin-2)/2)
 local capacity=(math.floor(mid/o.RoomMin)+math.floor((o.WidthMin-mid-2)/o.RoomMin))*math.floor((o.DepthMin-12)/(o.RoomMin+2))
 assert(capacity>=o.RoomsMin,'The smallest house cannot fit the minimum rooms. Increase house depth/width or reduce room count/size.')
 end
 for axis=1,2 do
  local at=0
  for cell=0,250 do
   local r=U.rng(U.hash(o.Seed,cell,axis,17));local pattern=U.copy(r:pick(self.patterns));r:shuffle(pattern)
   for _,length in ipairs(pattern) do local a=self.axes[axis];a[#a+1]={at=at,size=length,index=#a+1};at=at+length end
  end
 end
 self.road=({'floors_exterior_street_01_16','floors_exterior_street_01_0','floors_exterior_tilesandstone_01_4','blends_street_01_48'})[o.Roads]
 self.walk=({'floors_exterior_tilesandstone_01_8','floors_exterior_tilesandstone_01_3','floors_exterior_tilesandstone_01_5'})[o.Sidewalks]
 return self
end
function G:axisAt(axis,tile)
 local a=self.axes[axis];local lo,hi=1,#a
 while lo<=hi do local m=math.floor((lo+hi)/2);local p=a[m]
  if tile<p.at then hi=m-1 elseif tile>=p.at+p.size then lo=m+1 else return p end
 end
end
function G:locate(cx,cy)
 local x,y=self:axisAt(1,cx*8),self:axisAt(2,cy*8)
 if not x or not y then return end
 if AzasInfiniteGenerator and not AzasInfiniteGenerator.townAt(x.at,y.at) then return end
 return {x=x.at,y=y.at,w=x.size,h=y.size,ix=x.index,iy=y.index,key=x.at..'_'..y.at}
end
function G:nature(q)
 local mx,my=math.floor((q.ix-1)/4),math.floor((q.iy-1)/4);local k=mx..'_'..my
 if not self.districts[k] then
  local r=U.rng(U.hash(self.o.Seed,mx,my,711));local group={};self.districts[k]=group
  if r:chance(self.o.Wilderness) then
   local frontier={{r:int(0,2),r:int(0,2)}};local chosen={};local list={};local target=r:int(self.o.NatureMin,self.o.NatureMax)
   while #frontier>0 and #list<target do
    local index=r:int(1,#frontier);local p=table.remove(frontier,index);local id=p[1]..'_'..p[2]
    if not chosen[id] then
     chosen[id]=true;list[#list+1]=p
     for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do local x,y=p[1]+d[1],p[2]+d[2]
      if x>=0 and y>=0 and x<3 and y<3 then frontier[#frontier+1]={x,y} end
     end
    end
   end
   local allowed=true
   for _,p in ipairs(list) do
    local xx,yy=self.axes[1][mx*4+p[1]+1],self.axes[2][my*4+p[2]+1]
    if not xx or not yy or math.max(math.abs(xx.at+xx.size/2-C.spawnX),math.abs(yy.at+yy.size/2-C.spawnY))<self.o.CalmRadius+128 then allowed=false end
   end
   if allowed then
    local kind=r:chance(self.o.Meadows) and 'meadow' or 'forest';local lake=kind=='forest' and r:chance(self.o.Lakes)
    for i,p in ipairs(list) do group[(mx*4+p[1]+1)..'_'..(my*4+p[2]+1)]=lake and i==1 and 'lake' or kind end
   end
  end
 end
 return self.districts[k][q.ix..'_'..q.iy]
end
function G:lawn(p,x,y)
 local t=p:get(x,y,0);return not (p.utilityClearance and p.utilityClearance[U.key(x,y)]) and t and #t.stack==1 and t.stack[1]==grass and not p.blocked[U.key(x,y)] and not p.paths[U.key(x,y)]
end
function G:pave(p,x,y,w,h,floor)
 for yy=y,y+h-1 do for xx=x,x+w-1 do
  local t=p:get(xx,yy,0)
  if t and not p.blocked[U.key(xx,yy)] then
   if t.stack[1]==grass then t.stack[1]=floor or self.walk end
   p.paths[U.key(xx,yy)]=true
  end
 end end
end
function G:route(p,entry)
 -- Search only outdoors; all doors, driveways and alleys reach an existing public walk.
 local queue={{entry.x,entry.y}};local at=1;local prev={};local start=squareID(entry.x,entry.y,p.w);prev[start]=0;local found
 while at<=#queue do
  local cur=queue[at];at=at+1;local x,y=cur[1],cur[2];local id=squareID(x,y,p.w)
  if p.paths[U.key(x,y)] then found=id;break end
  for _,d in ipairs({{0,-1},{-1,0},{0,1},{1,0}}) do
   local xx,yy=x+d[1],y+d[2];local k=squareID(xx,yy,p.w);local t=p:get(xx,yy,0)
   if xx>=0 and yy>=0 and xx<p.w and yy<p.h and not prev[k] and t and (#t.stack==1 or p.gates and p.gates[U.key(xx,yy)]) and not p.blocked[U.key(xx,yy)] then
    prev[k]=id;queue[#queue+1]={xx,yy}
   end
  end
  if at%128==0 then U.pause() end
 end
 if not found then return false end
 local id=found
 p.accessPaths=p.accessPaths or {}
 while id~=0 do
  local x,y=(id-1)%p.w,math.floor((id-1)/p.w)
  self:pave(p,x,y,1,1,self.walk)
  p.accessPaths[U.key(x,y)]=true
  -- Widen whenever adjacent ground is free, without erasing a wall or furnishing.
  if self:lawn(p,x+1,y) then self:pave(p,x+1,y,1,1,self.walk) end
  id=prev[id]
 end
 return true
end
function G:accessory(p,x,y,w,h,garage)
 for yy=y-1,y+h+1 do for xx=x-1,x+w+1 do if not self:lawn(p,xx,yy) then return false end end end
 local door=x+1
 for yy=y,y+h-1 do for xx=x,x+w-1 do
  p:put(xx,yy,0,{'floors_interior_tilesandwood_01_0'});p:add(xx,yy,1,'roofs_01_22');p.blocked[U.key(xx,yy)]=true
 end end
 for xx=x,x+w-1 do
  if garage and xx>x and xx<=x+3 then p:add(xx,y,0,'walls_garage_01_'..(xx-x+2))
  elseif not garage and xx==door then p:add(xx,y,0,'walls_exterior_house_01_11');p:add(xx,y,0,'fixtures_doors_01_1')
  else p:add(xx,y,0,'walls_exterior_house_01_1') end
  p:add(xx,y+h,0,'walls_exterior_house_01_1');p.blocked[U.key(xx,y+h)]=true
 end
 for yy=y,y+h-1 do for _,xx in ipairs({x,x+w}) do p:add(xx,yy,0,'walls_exterior_house_01_0');p.blocked[U.key(xx,yy)]=true end end
 p:add(x+w,y+h,0,'walls_exterior_house_01_3');p.blocked[U.key(x+w,y+h)]=true
 if self.o.Furniture>0 then p:add(x+w-1,y+h-1,0,'carpentry_01_16') end
 local name=garage and 'istr_garagestorage' or 'istr_shed'
 p.buildings[#p.buildings+1]={rooms={{name=name,z=0,rects={U.rect(p.x+x,p.y+y,w,h)}},{name='emptyoutside',z=1,rects={U.rect(p.x+x,p.y+y,w,h)}}}}
 p.entries[#p.entries+1]={x=door,y=y-1};return true
end
function G:gazebo(p,x,y)
 for yy=y-1,y+5 do for xx=x-1,x+5 do if not self:lawn(p,xx,yy) then return false end end end
 self:pave(p,x,y,5,5,self.walk)
 for yy=y,y+4 do for xx=x,x+4 do p:add(xx,yy,1,'roofs_01_22') end end
 for _,xx in ipairs({x,x+4}) do for _,yy in ipairs({y,y+4}) do p:add(xx,yy,0,'fixtures_railings_01_73');p.blocked[U.key(xx,yy)]=true end end
 if self.o.Furniture>0 then
  for _,a in ipairs({{2,'furniture_tables_low_01_18'},{1,'furniture_seating_outdoor_01_16'},{3,'furniture_seating_outdoor_01_19'}}) do p:add(x+a[1],y+2,0,a[2]);p.blocked[U.key(x+a[1],y+2)]=true end
  if self.rng:chance(self.o.Stories) then p:extra({'D',x+2,y+2,0,'chess','furniture_tables_low_01_18',15/96,''}) end
 end
 p.entries[#p.entries+1]={x=x+2,y=y-1};return true
end
function G:farm(p,v)
 if self.o.FarmLayout==2 then return require('AIGTown/Farms').build(self,p,v) end
 local x,y,w,h=v.x,v.y,v.w,v.h;local cx,cy=x+math.floor(w/2),y+math.floor(h/2)
 self:pave(p,cx,y,2,h,self.walk);self:pave(p,x,cy,w,2,self.walk)
 p.entries[#p.entries+1]={x=cx,y=y}
 self:accessory(p,x+2,y+3,3,3,false)
 local animal=self.rng:chance(self.o.AnimalFarms) and w>=22 and h>=20
 if animal then
  local ax,ay=x+w-12,y+3
  for xx=ax,ax+8 do for _,yy in ipairs({ay,ay+9}) do p:add(xx,yy,0,xx==ax+4 and 'fixtures_doors_fences_01_1' or 'fencing_01_5');p.blocked[U.key(xx,yy)]=true end end
  for yy=ay,ay+8 do for _,xx in ipairs({ax,ax+9}) do p:add(xx,yy,0,'fencing_01_4');p.blocked[U.key(xx,yy)]=true end end
  p:add(ax+1,ay+1,0,'location_farm_accesories_01_14');p:add(ax+2,ay+1,0,'location_farm_accesories_01_15')
  p:extra({'F',ax,ay,9,9,self.rng:pick({'istr_chicken','istr_sheep'})});p.entries[#p.entries+1]={x=ax+4,y=ay-1}
  for yy=ay,ay+9 do for xx=ax,ax+9 do p.blocked[U.key(xx,yy)]=true end end
 else
  local row=0
  for xx=x+3,x+w-4,3 do for yy=y+3,y+h-4,3 do if self:lawn(p,xx,yy) then
   p:put(xx,yy,0,{'floors_exterior_natural_01_16','vegetation_farming_01_1'});p:extra({'C',xx,yy,crops[row%#crops+1]});p.blocked[U.key(xx,yy)]=true;row=row+1
  end end end
 end
end
function G:park(p,v)
 local cx,cy=v.x+math.floor(v.w/2),v.y+math.floor(v.h/2)
 self:pave(p,cx-1,v.y,2,v.h,self.walk);self:pave(p,v.x,cy-1,v.w,2,self.walk)
 p.entries[#p.entries+1]={x=cx,y=v.y}
 if self.o.Furniture>0 then
  p:add(cx+2,cy+2,0,'furniture_seating_outdoor_01_0');p:add(cx+3,cy+2,0,'furniture_seating_outdoor_01_1')
  p.blocked[U.key(cx+2,cy+2)]=true;p.blocked[U.key(cx+3,cy+2)]=true
 end
 if self.o.Decoration>0 then p:add(cx+3,cy-3,0,'location_entertainment_gallery_02_52');p.blocked[U.key(cx+3,cy-3)]=true end
end
function G:court(p,v,seed)
 if v.w<29 or v.h<35 then return false end
 for j,offset in ipairs({{1,1},{15,1},{1,12},{15,12},{1,23}}) do
  local b=D.new(self.o,U.hash(seed,j,0,911),7,5,j<=2 and 'S' or 'N',true);p:stamp(b,v.x+offset[1],v.y+offset[2])
 end
 self:gazebo(p,v.x+17,v.y+25);return true
end
function G:lot(p,v,index,seed)
 local o,r=self.o,self.rng
 local farm=v.farmPlanned
 if farm==nil then farm=o.FarmEvery>0 and (seed%o.FarmEvery+index)%o.FarmEvery==0 end
 if farm then v.farm=true;self:farm(p,v);return end
 local destination
 if (o.LandmarkEvery or 0)>0 and U.hash(seed,index,0,1517)%o.LandmarkEvery==0 then
  destination=o.theme and o.theme.destination or N.themes[seed%#N.themes+1].destination
 end
 if not destination and (o.CourtyardGroups or 0)>0 and r:chance(math.min(100,o.CourtyardGroups+(o.CommunalSpace or 0)/5)) then
  if require('AIGTown/Courtyards').build(self,p,v,U.hash(seed,index,0,1619)) then return end
  if (o.CommunalSpace or 0)>=50 and self:court(p,v,seed) then v.court=true;return end
 end
 if not destination and r:chance(o.Parks) then v.park=true;self:park(p,v);return end
 if not destination and r:chance(o.Cottages*(o.LotMix==4 and 3 or 1)) and self:court(p,v,seed) then v.court=true;return end
 local faces={};for _,face in ipairs({'N','E','S','W'}) do
  local horizontal=face=='N' or face=='S'
  local maxw=math.min(o.WidthMax,(horizontal and v.w or v.h)-10)
  local maxh=math.min(o.DepthMax,(horizontal and v.h or v.w)-10)
  if maxw>=o.WidthMin and maxh>=o.DepthMin then faces[#faces+1]={face=face,maxw=maxw,maxh=maxh} end
 end
 assert(#faces>0,'A parcel cannot fit the smallest house')
 local face=r:pick(faces);local width=r:int(o.WidthMin,face.maxw);local depth=r:int(o.DepthMin,face.maxh)
 local buildingSeed=U.hash(seed,index,0,913)
 local bo=N.forBuilding(o,buildingSeed,destination)
 if (o.Additions or 0)>0 then bo=U.copy(bo);bo.AdditionLimitW=v.w-6 end
 local b=D.new(bo,buildingSeed,width,depth,face.face,false)
 if destination then v.destination=destination;p.features.destinations=(p.features.destinations or 0)+1 end
 local x,y=v.x+1,v.y+1;p:stamp(b,x,y);v.house={x=x,y=y,w=b.w,h=b.h}
 -- Dedicated parking sits outside the entire balcony/fire-escape footprint.
 local dx,dy,horizontal
 horizontal=face.face=='N' or face.face=='S'
 if horizontal then dx=v.x+v.w-5;dy=v.y+2;self:pave(p,dx,v.y,4,9,self.road)
 else dx=v.x+2;dy=v.y+v.h-5;self:pave(p,v.x,dy,9,4,self.road) end
 p:extra({'V',dx,dy,face.face});p.entries[#p.entries+1]={x=dx,y=dy}
 -- A connected two-tile service alley remains clear behind each parcel.
 self:pave(p,v.x,v.y+v.h-2,v.w,2,b.purpose=='home' and self.walk or self.road);p.entries[#p.entries+1]={x=v.x,y=v.y+v.h-2}
 if o.Garages>0 and r:chance(o.Garages) then
  local gx,gy=horizontal and dx-1 or v.x+v.w-7,horizontal and dy+9 or dy-8
  if gx>=v.x and gy>=v.y and gx+5<v.x+v.w and gy+7<v.y+v.h-2 and self:accessory(p,gx,gy,4,6,true) then
   self:pave(p,gx+1,gy-3,3,3,self.road)
  end
 end
 if r:chance(o.Sheds) then
  for _,q in ipairs({{v.x+v.w-6,v.y+v.h-7},{v.x+2,v.y+v.h-7},{v.x+v.w-6,v.y+12}}) do
   if self:accessory(p,q[1],q[2],3,3,false) then break end
  end
 end
 local sy=v.y+v.h-3
 for sx=v.x+2,v.x+v.w-6 do
  local okay=true;for xx=sx,sx+3 do if not self:lawn(p,xx,sy) then okay=false end end
  if okay then
   for j,s in ipairs(b.purpose=='home' and {'trashcontainers_01_16','trashcontainers_01_0'} or {'trashcontainers_01_10','trashcontainers_01_11','trashcontainers_01_16','trashcontainers_01_0'}) do p:add(sx+j-1,sy,0,s);p.blocked[U.key(sx+j-1,sy)]=true end
   if b.purpose~='home' and r:chance(o.Stories) then p:extra({'D',sx,sy+1,0,'alley-salvage',self.road,0,''}) end
   break
  end
 end
end
function G:landscape(p)
 local o,r=self.o,self.rng
 for _,v in ipairs(p.parcels) do
  local target=math.floor((v.park and 12 or 6)*o.Trees/100+.5);local added=0
  -- Shuffle a coarse grid and jitter within it instead of sorting every tile.
  local points={};for y=v.y+2,v.y+v.h-2,4 do for x=v.x+2,v.x+v.w-2,4 do points[#points+1]={x+r:int(-1,1),y+r:int(-1,1)} end end;r:shuffle(points)
  for _,q in ipairs(points) do
   if added>=target then break end
   local x,y=q[1],q[2];local good=self:lawn(p,x,y) and not v.farm
   for _,t in ipairs(p.trees) do if (x-t[1])^2+(y-t[2])^2<16 then good=false;break end end
   if good then p:add(x,y,0,r:pick(trees));p.trees[#p.trees+1]={x,y};added=added+1 end
  end
  if not v.farm then for y=v.y+1,v.y+v.h-2 do for x=v.x+1,v.x+v.w-2 do if self:lawn(p,x,y) then
   local near=p.paths[U.key(x-1,y)] or p.paths[U.key(x+1,y)] or p.paths[U.key(x,y-1)] or p.paths[U.key(x,y+1)]
   local n=U.hash(o.Seed,p.x+x,p.y+y,331)
   if near and n%400<o.Planting then p:add(x,y,0,flowers[n%#flowers+1])
   elseif n%4000<o.Planting then p:add(x,y,0,bushes[n%#bushes+1])
   elseif n%10000<o.Decoration then p:add(x,y,0,'vegetation_ornamental_01_'..({24,25,48,49,50,51,56,57})[n%8+1])
   elseif n%100<o.Overgrowth and U.hash(o.Seed,math.floor((p.x+x)/4),math.floor((p.y+y)/4),887)%100<o.Overgrowth then p:add(x,y,0,n%4==0 and 'd_plants_1_'..(n%8) or 'e_newgrass_1_'..(8+n%6)) end
  end end;U.pause() end end
 end
 -- One owner for each boundary. Openings follow the already connected paths.
 local used={}
 for _,v in ipairs(p.parcels) do if not v.farm and not v.court and r:chance(o.Fences) then
  local style=o.FenceStyle==1 and r:int(2,5) or o.FenceStyle
  local function edge(x,y,n)
   local k=U.key(x,y)..(n and 'N' or 'W');if used[k] then return end;used[k]=true
   if not self:lawn(p,x,y) or p.paths[U.key(x-(n and 0 or 1),y-(n and 1 or 0))] then return end
   local pair=({[2]={4,5},[3]={16,17},[4]={40,41},[5]={4,5}})[style]
   p:add(x,y,0,style==5 and 'vegetation_ornamental_01_'..(n and 4 or 5) or 'fencing_01_'..pair[n and 2 or 1])
  end
  for x=v.x,v.x+v.w-1 do edge(x,v.y,true) end
  for y=v.y,v.y+v.h-1 do edge(v.x,y,false) end
  if v.x+v.w==p.w-o.SidewalkWidth then for y=v.y,v.y+v.h-1 do edge(v.x+v.w-1,y,false) end end
  if v.y+v.h==p.h-o.SidewalkWidth then for x=v.x,v.x+v.w-1 do edge(x,v.y+v.h-1,true) end end
 end end
end
function G:wilderness(p,kind)
 if (self.o.NatureTrails or 0)>0 and self.rng:chance(self.o.NatureTrails) then return require('AIGTown/Nature').build(self,p,kind) end
 local r,o=self.rng,self.o;local phase=r:int(0,10000)/1000;local cx,cy=p.w*(.48+.04*math.sin(phase)),p.h*(.5+.04*math.cos(phase))
 local bank=math.max(12,o.RoadWidth+o.SidewalkWidth+4)
 local rx=math.min(p.w*.29,math.min(cx-bank,p.w-bank-cx)/1.4);local ry=math.min(p.h*.29,math.min(cy-bank,p.h-bank-cy)/1.4)
 for y=0,p.h-1 do for x=0,p.w-1 do if self:lawn(p,x,y) then
  local water=false
  if kind=='lake' then
   local u,v=(x-cx)/rx,(y-cy)/ry;local a=math.atan2(v,u)
   local radius=1+.19*math.sin(3*a+phase)+.11*math.cos(5*a-phase)+.06*math.sin(9*a+phase)
   for _,inlet in ipairs({phase+.7,phase+3.6}) do local d=math.atan2(math.sin(a-inlet),math.cos(a-inlet));radius=radius-.24*math.exp(-d*d/.06) end
   water=u*u+v*v<radius*radius
  end
  local n=U.hash(o.Seed,p.x+x,p.y+y,811)
  if water then p:put(x,y,0,{'blends_natural_02_0'})
  elseif kind~='meadow' and x%4==n%3 and y%4==math.floor(n/3)%3 and n%250<o.Trees then p:add(x,y,0,trees[n%#trees+1])
  elseif n%2400<o.Planting then p:add(x,y,0,flowers[n%#flowers+1])
  elseif n%5000<o.Planting then p:add(x,y,0,bushes[n%#bushes+1])
  elseif n%100<o.Overgrowth then p:add(x,y,0,'e_newgrass_1_'..(8+n%6)) end
 end end;U.pause() end
end
function G:build(q)
 if AzasInfiniteGenerator and AzasInfiniteGenerator.hamletAt and AzasInfiniteGenerator.hamletAt(q.x,q.y) then return require("AIGTown/Hamlets").build(self,q) end
 self.baseOptions=self.baseOptions or self.o;self.o=N.forBlock(self.baseOptions,q.x,q.y)
 local o=self.o;local seed=U.hash(o.Seed,q.x,q.y,901);self.rng=U.rng(seed)
 local p=P.new(q.x,q.y,q.w,q.h);p.identity='lua10';p.kind=self:nature(q) or 'commons'
 p.neighborhood=o.theme and o.theme.name or nil
 local edge=o.RoadWidth+o.SidewalkWidth
 local vx,vert=N.street(o,q,1);local hy,horiz=N.street(o,q,2)
 local vo,ho=math.floor((o.RoadWidth-vx)/2),math.floor((o.RoadWidth-hy)/2)
 for y=0,p.h-1 do for x=0,p.w-1 do
  local street=x<o.RoadWidth or y<o.RoadWidth;local walk=x<edge or y<edge or x>=p.w-o.SidewalkWidth or y>=p.h-o.SidewalkWidth
  local surface=street and grass or walk and self.walk or grass
  if x>=vo and x<vo+vx then surface=vert=='walk' and self.walk or vert=='lane' and 'blends_street_01_48' or self.road end
  if y>=ho and y<ho+hy then surface=horiz=='walk' and self.walk or horiz=='lane' and 'blends_street_01_48' or self.road end
  p:put(x,y,0,{surface})
  if street or walk then p.paths[U.key(x,y)]=true end
 end;U.pause() end
 if p.kind~='commons' then self:wilderness(p,p.kind)
 else
  local growth=require 'AIGTown/Growth'
  if (o.Growth or 0)>0 then p.center=growth.context(self,q) end
  local grid=growth.grid(self,p,self:grids(p.w,p.h));local lots=self:parcels(p,grid)
  if (o.Growth or 0)>0 or (o.MergeFarms or 0)>0 then growth.farms(self,p,lots,seed) end
  for index,v in ipairs(lots) do if not v.mergedInto then
   p.parcels[#p.parcels+1]=v;self:lot(p,v,index,seed);U.pause()
   if p.accessError then return nil,p.accessError end
  end end
  if self.rng:chance(o.PairedHomes) then
   local placed=false
   for y=edge+3,p.h-8,3 do if placed then break end;for x=edge+3,p.w-8,3 do
    local near=0;for _,v in ipairs(p.parcels) do if v.house then local h=v.house;if math.abs(x+2-h.x-h.w/2)+math.abs(y+2-h.y-h.h/2)<50 then near=near+1 end end end
    if near>=2 and self:gazebo(p,x,y) then placed=true;break end
   end;U.pause() end
  end
  -- Only streets count as destinations while joining disconnected local drives.
  p.paths={};for y=0,p.h-1 do for x=0,p.w-1 do if x<edge or y<edge or x>=p.w-o.SidewalkWidth or y>=p.h-o.SidewalkWidth then p.paths[U.key(x,y)]=true end end end
  for _,e in ipairs(p.entries) do
   local okay=self:route(p,e)
   if not okay and o.RepairAccess==2 and require('AIGTown/Repair').route(self,p,e) then okay=self:route(p,e) end
   if not okay then return nil,'Access check: no outdoor route from '..(p.x+e.x)..', '..(p.y+e.y) end
   U.pause()
  end
  -- Protect every paved surface, including the full width of each alley/drive.
  for _,t in ipairs(p.order) do if t.z==0 and (t.stack[1]==self.road or t.stack[1]==self.walk) then p.paths[U.key(t.x,t.y)]=true end end
  if o.UtilityLines==2 then require('AIGTown/Utilities').build(self,p) end
  self:landscape(p)
  if o.UtilityLines==1 then
  for y=edge+4,p.h-o.SidewalkWidth-1,20 do if self:lawn(p,edge,y) then
   p:add(edge,y,0,'lighting_outdoor_01_16');p:add(edge,y,1,'lighting_outdoor_01_16');p:add(edge,y,1,'electricity_pylon_154')
  end end
  for x=edge+4,p.w-o.SidewalkWidth-1,20 do if self:lawn(p,x,edge) then
   p:add(x,edge,0,'lighting_outdoor_01_16');p:add(x,edge,1,'lighting_outdoor_01_16');p:add(x,edge,1,'electricity_pylon_154')
  end end
  for y=0,p.h-1 do p:add(edge,y,1,'electricity_pylon_162') end
  for x=0,p.w-1 do p:add(x,edge,1,'electricity_pylon_164') end
  end
 end
 for y=0,p.h-1 do for x=0,p.w-1 do
  local t=p:get(x,y,0)
  if #t.stack==1 and t.stack[1]==self.road then
   local n=U.hash(o.Seed,p.x+x,p.y+y,891)
   if n%1200<o.StreetWear then p:add(x,y,0,'d_streetcracks_1_'..(n%24)) end
   if n%4500<o.StreetWear then p:add(x,y,0,'blends_streetoverlays_01_'..(n%2)) end
   if n%3000<o.Trash then p:add(x,y,0,'trash_01_'..(8+n%5)) end
  end
 end;U.pause() end
 if o.AccessCheck==2 then local problem=(o.RepairAccess==2 and require('AIGTown/Repair') or require('AIGTown/Access')).block(p);if problem then return nil,problem end end
 require('AIGTown/LocalStories').connect(p,o)
 return p:finish()
end
return G
