local U=require 'AIGTown/Util'
local T={}
function T.context(g,q)
 local o=g.o;local spacing=o.ConnectionSpacing or 1536
 local ox=32768+math.floor((q.x-32768)/spacing)*spacing;local oy=32768+math.floor((q.y-32768)/spacing)*spacing
 g.centers=g.centers or {};local key=ox..'_'..oy;local c=g.centers[key]
 if not c then
  local sx,sy,n=0,0,0;local maxx,maxy=ox+128,oy+128
  local x=math.max(0,ox);local extent=o.TownExtent or 768
  while x<math.min(64256,ox+extent) do local ax=g:axisAt(1,x);local y=math.max(0,oy)
   while y<math.min(64256,oy+extent) do local ay=g:axisAt(2,y)
    if not AzasInfiniteGenerator or not AzasInfiniteGenerator.townAt or AzasInfiniteGenerator.townAt(ax.at,ay.at) then
     sx=sx+ax.at+ax.size/2;sy=sy+ay.at+ay.size/2;n=n+1;maxx=math.max(maxx,ax.at+ax.size);maxy=math.max(maxy,ay.at+ay.size)
    end
    y=ay.at+ay.size
   end
   x=ax.at+ax.size;U.pause()
  end
  c={x=n>0 and sx/n or ox+128,y=n>0 and sy/n or oy+128,radius=math.max(128,math.max(maxx-ox,maxy-oy)*.65)};g.centers[key]=c
 end
 return c
end
function T.density(c,x,y) return math.max(0,1-math.sqrt((x-c.x)^2+(y-c.y)^2)/c.radius) end
function T.grid(g,p,choices)
 if (g.o.Growth or 0)==0 then return g.rng:pick(choices) end
 local target=g.o.LotsMin+(g.o.LotsMax-g.o.LotsMin)*T.density(p.center,p.x+p.w/2,p.y+p.h/2)
 if not g.rng:chance(g.o.Growth) then return g.rng:pick(choices) end
 local best={};local distance=999
 for _,v in ipairs(choices) do local d=math.abs(v[1]*v[2]-target)
  if d<distance then distance=d;best={v} elseif d==distance then best[#best+1]=v end
 end
 return g.rng:pick(best)
end
function T.farms(g,p,lots,seed)
 local o=g.o
 for i,v in ipairs(lots) do
  local farm=o.FarmEvery>0 and (seed%o.FarmEvery+i)%o.FarmEvery==0
  if (o.Growth or 0)>0 and o.FarmEvery>1 then
   local density=T.density(p.center,p.x+v.x+v.w/2,p.y+v.y+v.h/2)
   local factor=1+(o.Growth/100)*(.7-1.2*density)
   farm=U.hash(seed,i,0,1733)%10000<10000/o.FarmEvery*factor
  end
  v.farmPlanned=farm
 end
 for i,v in ipairs(lots) do local next=lots[i+1]
  if v.farmPlanned and not v.mergedInto and next and next.y==v.y and next.h==v.h and v.x+v.w==next.x
   and (o.MergeFarms or 0)>0 and U.hash(seed,i,0,1737)%100<o.MergeFarms then
   v.w=v.w+next.w;v.joinedPlots=2;next.mergedInto=i
  end
 end
end
return T
