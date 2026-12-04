function getText(s)return s end
require 'Farming/farming_vegetableconf'
require 'Farming/farming_vegetableconf_vegetables'
require 'Farming/farming_vegetableconf_vegetables_sprites'
local K=require 'AIGTown/Content'
local seeds={'Carrots','Cabbages','Broccoli','Potatoes','Tomato','Corn','Lettuce','Onion','Barley','Wheat'}
local crops={};local plows=0;local loads=0;local made=0
local function list(t)return {size=function()return #t end,get=function(_,i)return t[i+1]end}end
function instanceof(o,kind)return o.class==kind end
local function object(sprite,tag,class)
 local md={LCL_tag=tag};local items={}
 local container={getItems=function()return list(items)end,isHasBeenLooted=function()return false end,AddItem=function(_,id)items[#items+1]=id;return {}end}
 return {class=class,items=items,getModData=function()return md end,getSprite=function()return {getName=function()return sprite end}end,getObjectIndex=function()return 0 end,getContainer=function()return container end}
end
local function square(x,sprite,tag,class)
 local md={LCL_done=true};local objects={object(sprite,tag,class)}
 local sq={objects=objects,getX=function()return x end,getY=function()return 10 end,getZ=function()return 0 end,getModData=function()return md end,getObjects=function()return list(objects)end}
 function sq:transmitRemoveItemFromSquare(o)assert(objects[1]==o);table.remove(objects,1)end
 function sq:AddSpecialObject(o,index)assert(index==0);objects[1]=o end
 return sq
end
local farm={hoursElapsed=100,getLuaObjectAt=function(_,x)return crops[x]end}
function farm:plow(sq)
 plows=plows+1
 crops[sq:getX()]={seed=function(self,s)self.typeOfSeed=s end,setSpriteName=function(self,s)self.sprite=s end,setObjectName=function()end,saveData=function(self)self.saved=true end}
end
SFarmingSystem={instance=farm}
local mature={}
for i,seed in ipairs(seeds)do
 local sq=square(i,'vegetation_farming_01_1',true)
 K.crop({'C',i,10,seed},sq);K.crop({'C',i,10,seed},sq)
 local p=crops[i];local prop=farming_vegetableconf.props[seed]
 assert(p.typeOfSeed==seed and p.nbOfGrow==prop.fullGrown and p.hasVegetable and p.hasSeeds and p.saved)
 assert(p.sprite==farming_vegetableconf.sprite[seed][prop.fullGrown]);mature[seed]=p.sprite
 crops[i]=nil;K.crop({'C',i,10,seed},sq);assert(not crops[i],'Harvest regenerated')
end
assert(plows==#seeds)
local sq=square(99,'vegetation_farming_01_1',true);local existing={};crops[99]=existing;K.crop({'C',99,10,seeds[1]},sq);assert(crops[99]==existing and plows==#seeds)
sq=square(100,'vegetation_farming_01_1',false);K.crop({'C',100,10,seeds[1]},sq);assert(plows==#seeds)
sq=square(101,'vegetation_farming_01_1',true);SFarmingSystem.instance=nil;assert(K.crop({'C',101,10,seeds[1]},sq)==false and not sq:getModData().LCL_crop)
SFarmingSystem.instance=farm;K.crop({'C',101,10,seeds[1]},sq);assert(plows==#seeds+1)
local system={getLuaObjectOnSquare=function()return nil end,loadIsoObject=function()loads=loads+1 end}
SFeedingTroughSystem={instance=system};FluidType={TaintedWater='tainted'}
IsoFeedingTrough={new=function(_,sprite)
 made=made+1;local o=object(sprite,true,'IsoFeedingTrough')
 o.setNorth=function(self,n)self.north=n end;o.initWithDef=function()end
 o.getFluidContainer=function()return {}end;o.getMaxWater=function()return 50 end
 o.addWater=function(self,kind,n)assert(kind=='tainted');self.water=n end
 o.checkOverlayFull=function()end;o.transmitCompleteItemToClients=function()end
 return o
end}
for _,kind in ipairs({'feed','water'}) do
 local sprite='location_farm_accesories_01_'..(kind=='feed' and 14 or 15)
 sq=square(110,sprite,true);K.trough({'T',110,10,kind},sq)
 local o=sq.objects[1];assert(o.class=='IsoFeedingTrough' and o:getModData().LCL_tag)
 assert(kind=='feed' and #o.items==20 or kind=='water' and o.water==50)
 o.water=0;for i=#o.items,1,-1 do table.remove(o.items,i)end
 K.trough({'T',110,10,kind},sq);assert(o.water==0 and #o.items==0,'Used trough refilled')
end
assert(made==2 and loads==2)
sq=square(120,'location_farm_accesories_01_14',false);local original=sq.objects[1];K.trough({'T',120,10,'feed'},sq);assert(sq.objects[1]==original and made==2)
sq=square(121,'location_farm_accesories_01_14',true);SFeedingTroughSystem.instance=nil
assert(K.trough({'T',121,10,'feed'},sq)==false and not sq:getModData().LCL_trough)
SFeedingTroughSystem.instance=system;K.trough({'T',121,10,'feed'},sq);assert(made==3)
sq=square(122,'location_farm_accesories_01_14',true);sq.objects[1]=IsoFeedingTrough.new(sq,'location_farm_accesories_01_14');local before=made
K.trough({'T',122,10,'feed'},sq);assert(made==before and #sq.objects[1].items==20)
-- A native callback can have registered the new trough before our extra runs.
local captured,updated=0,0
system.getLuaObjectOnSquare=function()return {stateFromIsoObject=function(_,o)captured=#o.items end,updateOnClient=function()updated=updated+1 end}end
sq=square(123,'location_farm_accesories_01_14',true);sq.objects[1]=IsoFeedingTrough.new(sq,'location_farm_accesories_01_14')
K.trough({'T',123,10,'feed'},sq);assert(captured==20 and updated==1,'Registered native trough lost its new supplies')
REPORT={nativeCropTypes=#seeds,matureSprites=mature,cropPersistence=true,troughPersistence=true,troughOwnership=true,engineDoubles=true,liveGameplay=false}
