local U=require 'AIGTown/Util'
local N={}
N.themes={
 {name='Artists',taste='collector',exterior=3,floor=2,shop='gallery',destination='gallery',scene='art-studio'},
 {name='Gardeners',taste='gardener',exterior=2,floor=2,shop='grocery',destination='seedlibrary',scene='seed-exchange'},
 {name='Makers',taste='maker',exterior=6,floor=5,shop='workshop',destination='repairhall',scene='repair-project'},
 {name='Musicians',taste='musician',exterior=4,floor=3,shop='music',destination='rehearsalhall',scene='rehearsal'},
 {name='Hosts',taste='host',exterior=3,floor=4,shop='convenience',destination='foodhall',scene='shared-supper'},
 {name='Readers',taste='reader',exterior=2,floor=2,shop='homeoffice',destination='library',scene='reading-circle'},
}
function N.forBlock(o,x,y)
 if o.Character~=2 then return o end
 local out=U.copy(o);local seed=U.hash(o.Seed,math.floor(x/512),math.floor(y/512),1511)
 local i=o.Theme and o.Theme>1 and o.Theme-1 or seed%#N.themes+1
 out.theme=N.themes[i];out.neighborhoodSeed=seed
 local greenery=(o.Greenery or 65)/65
 out.Trees=math.min(250,math.floor(o.Trees*greenery));out.Planting=math.min(250,math.floor(o.Planting*greenery))
 local wear=1.5*(1-(o.Maintenance or 80)/100)
 for _,key in ipairs({'Decay','StreetWear','Trash','BrokenFurniture','BrokenWindows'}) do out[key]=math.min(100,math.floor(o[key]*wear)) end
 out.Parks=math.min(25,o.Parks+math.floor((o.CommunalSpace or 0)/15))
 return out
end
function N.forBuilding(o,seed,destination)
 if o.Character~=2 and not destination then return o end
 local out=U.copy(o);local r=U.rng(U.hash(seed,0,0,1513))
 if o.theme then
  local chance=math.max(0,(o.Consistency or 75)-(o.Eccentricity or 0)*.25)
  if r:chance(chance) then
   if o.Exterior==1 then out.Exterior=o.theme.exterior end
   if o.Floors==1 then out.Floors=o.theme.floor end
  end
  out.preferredShop=o.theme.shop;out.preferredTaste=o.theme.taste;out.activity=o.theme.scene
  if o.SettlementStyle~=2 then out.Balconies=math.min(100,o.Balconies+math.floor((o.Eccentricity or 0)/5)) end
 end
 out.destination=destination;return out
end
function N.street(o,q,axis)
 if not o.StreetPattern or o.StreetPattern==1 then return o.RoadWidth,'main' end
 local origin=axis==1 and q.x or q.y;local index=axis==1 and q.ix or q.iy
 local spacing=o.ConnectionSpacing or 1536
 if (origin-32768)%spacing==0 or index%3==0 then return o.RoadWidth,'main' end
 if o.StreetPattern==3 or U.hash(o.Seed,q.x,q.y,1600+axis)%100<(o.CommunalSpace or 0)/3 then
  return math.max(2,o.SidewalkWidth),'walk'
 end
 return math.min(o.RoadWidth,3),'lane'
end
return N
