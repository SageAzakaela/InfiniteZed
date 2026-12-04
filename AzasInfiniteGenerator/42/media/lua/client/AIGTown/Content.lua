local C=require 'AIGTown/Config'
local Loot=require 'AIGTown/Loot'
local Stories=require 'AIGTown/StoryLoot'
local K={}
local function hash(x,y,z) return (C.seed+x*7381+y*19391+(z or 0)*104729)%2147483647 end
function K.stock(sq,options)
 local objects=sq:getObjects();local room=sq:getRoom();local name=room and room:getName() or ''
 name=string.match(name,'(istr_.+)$') or name
 for i=0,objects:size()-1 do
  local o=objects:get(i);local md=o:getModData()
  local sp=o:getSprite();local sprite=sp and sp:getName() or ''
  local trough=sprite=='location_farm_accesories_01_14' or sprite=='location_farm_accesories_01_15'
  if md.LCL_tag and not md.LCL_stocked and not trough then
   md.LCL_stocked=true
   for j=0,o:getContainerCount()-1 do
    local container=o:getContainerByIndex(j);container:setExplored(true)
    if container:getItems():size()==0 and not container:isHasBeenLooted() then
     for _,id in ipairs(Loot.items(sq:getX(),sq:getY(),j,name,container:getType(),sq:getZ())) do
      assert(container:AddItem(id),'Unknown supply item: '..id)
     end
    end
   end
  end
 end
end
local breeds={}
function K.animal(kind,sq)
 if sq:getZ()~=0 then return end
 local list=getCell():getAnimals();local count=0
 for i=0,list:size()-1 do
  local a=list:get(i)
  if math.abs(a:getX()-sq:getX())<64 and math.abs(a:getY()-sq:getY())<64 then count=count+1 end
 end
 if count>=24 then return end
 if not breeds[kind] then
  local defs=getAllAnimalsDefinitions()
  for i=0,defs:size()-1 do
   local d=defs:get(i)
   if d:getAnimalType()==kind then
    breeds[kind]=d:getBreedByName(({rat='grey',mouse='golden',hen='rhodeisland',ewe='suffolk'})[kind]);break
   end
  end
 end
 if breeds[kind] then
  local a=assert(addAnimal(getCell(),sq:getX(),sq:getY(),0,kind,breeds[kind]));a:getModData().LCL_animal=true;a:addToWorld()
 end
end
function K.scene(a,sq)
 local key=table.concat(a,'|');local md=sq:getModData();md.LCL_scenes=md.LCL_scenes or {}
 if md.LCL_scenes[key] then return end
 md.LCL_scenes[key]=true -- Claim before non-idempotent effects, including item insertion.
 local kind=a[5];local objects=sq:getObjects();local anchor
 for i=0,objects:size()-1 do
  local o=objects:get(i);local sp=o:getSprite()
  if o:getModData().LCL_tag and sp then
   if a[6]~='' and sp:getName()==a[6] or a[6]=='' and (kind=='broken-window' or kind=='boarded-window') and instanceof(o,'IsoWindow') then anchor=o;break end
  end
 end
 if string.sub(kind,1,7)=='vermin-' then K.animal(string.sub(kind,8),sq);return end
 if kind=='broken-window' or kind=='boarded-window' then
  if not anchor or not instanceof(anchor,'IsoWindow') or anchor:isSmashed() or anchor:isBarricaded() then return end
  if kind=='broken-window' then anchor:setSmashed(true);if sq:getZ()==0 then anchor:addBrokenGlass(true) end
  else local b=assert(IsoBarricade.AddBarricadeToObject(anchor,false));b:addPlank(nil,nil);b:addPlank(nil,nil) end
  return
 end
 if not Stories.profiles[kind] then return end
 if a[6]~='' and not anchor then return end
 for i=0,objects:size()-1 do if instanceof(objects:get(i),'IsoWorldInventoryObject') then return end end
 local surface=anchor and anchor:getSurfaceOffsetNoTable()/96 or tonumber(a[7]) or 0
 local items,profile=Stories.items(kind,sq:getX(),sq:getY(),sq:getZ())
 for i,id in ipairs(items) do
  local item=assert(sq:AddWorldInventoryItem(id,.2+(i%3)*.2,.25+math.floor(i/3)*.2,surface))
  if (kind=='roof-supper' or kind=='cookout') and id=='Base.Burger' then item:setCooked(true) end
 end
 local note=assert(sq:AddWorldInventoryItem('Base.SheetPaper2',.55,.65,surface));note:setName(profile.title);note:addPage(1,profile.text..'\n\n'..(a[8] or ''))
end
function K.crop(a,sq)
 local md=sq:getModData();if md.LCL_crop then return end
 if not SFarmingSystem or not SFarmingSystem.instance then return false end
 local farm=SFarmingSystem.instance;local seed=a[4];local prop=assert(farming_vegetableconf.props[seed],'Unknown crop')
 md.LCL_crop=true
 if farm:getLuaObjectAt(sq:getX(),sq:getY(),0) then return end
 local objects=sq:getObjects();local marker
 for i=0,objects:size()-1 do local o=objects:get(i);if o:getModData().LCL_tag and o:getSprite():getName()=='vegetation_farming_01_1' then marker=o;break end end
 if not marker then return end
 sq:transmitRemoveItemFromSquare(marker,false);farm:plow(sq)
 local p=assert(farm:getLuaObjectAt(sq:getX(),sq:getY(),0));p:seed(seed,10)
 p.nbOfGrow=prop.fullGrown;p.state='seeded';p.health=100;p.waterLvl=math.min(100,prop.waterLvlMax or 100)
 p.waterNeeded=prop.waterNeeded or prop.waterLvl;p.waterNeededMax=prop.waterLvlMax
 p.hasVegetable=true;p.hasSeed=true;p.hasSeeds=true;p.mildewLvl=0;p.aphidLvl=0;p.fliesLvl=0;p.slugsLvl=0;p.fertilizer=0
 p.hasWeeds=false;p.cursed=false;p.naturalLight=1;p.bonusYield=true;p.compost=true
 p.lastWaterHour=farm.hoursElapsed;p.nextGrowing=farm.hoursElapsed+(prop.timeToGrow or 48)
 p:setSpriteName(assert(farming_vegetableconf.getSpriteName(p)));p:setObjectName(farming_vegetableconf.getObjectName(p));p:saveData()
end
function K.trough(a,sq)
 local md=sq:getModData();if md.LCL_trough then return end
 if not SFeedingTroughSystem or not SFeedingTroughSystem.instance or not IsoFeedingTrough then return false end
 local system=SFeedingTroughSystem.instance;local objects=sq:getObjects();local target
 local sprite='location_farm_accesories_01_'..(a[4]=='water' and 15 or 14)
 for i=0,objects:size()-1 do local o=objects:get(i);local sp=o:getSprite()
  if o:getModData().LCL_tag and sp and sp:getName()==sprite then target=o;break end
 end
 -- Never convert or refill a player replacement. Claim before inserting supplies.
 md.LCL_trough=true
 if not target then return end
 if not instanceof(target,'IsoFeedingTrough') then
  local old=system:getLuaObjectOnSquare(sq)
  if old then system:removeLuaObject(old) end
  local index=target:getObjectIndex();local tag=target:getModData().LCL_tag
  sq:transmitRemoveItemFromSquare(target,false)
  target=IsoFeedingTrough.new(sq,sprite,nil);target:setNorth(a[4]=='water');target:initWithDef()
  target:getModData().LCL_tag=tag;target:getModData().LCL_stocked=true
  sq:AddSpecialObject(target,index)
 end
 local container=target:getContainer()
 if a[4]=='water' then
  if target:getFluidContainer() then target:addWater(FluidType.TaintedWater,target:getMaxWater()) end
 elseif container and container:getItems():size()==0 and not container:isHasBeenLooted() then
  for i=1,20 do assert(container:AddItem('Base.HayTuft'),'Unknown animal feed') end
 end
 local current=system:getLuaObjectOnSquare(sq)
 if current then current:stateFromIsoObject(target);current:updateOnClient()
 else system:loadIsoObject(target) end
 target:checkOverlayFull(false);target:transmitCompleteItemToClients()
end
function K.extra(a,options)
 local x,y=tonumber(a[2]),tonumber(a[3]);local z=a[1]=='D' and tonumber(a[4]) or 0
 local sq=getCell():getGridSquare(x,y,z);if not sq or not sq:getModData().LCL_done then return false end
 if a[1]=='D' then K.scene(a,sq)
 elseif a[1]=='C' then return K.crop(a,sq)
 elseif a[1]=='T' then return K.trough(a,sq)
 elseif a[1]=='V' then
  local md=sq:getModData();if md.LCL_car then return end
  if hash(x,y,0)%100>=options.Cars then md.LCL_car=true;return end
  local scripts={'Base.CarNormal','Base.SmallCar','Base.CarStationWagon','Base.PickUpTruck','Base.Van'}
  local north=a[4]=='N' or a[4]=='S';local target=getCell():getGridSquare(x+1,y+(north and 2 or 1),0)
  if not target or not target:getModData().LCL_done then return false end
  md.LCL_car=true
  if target:isFree(false) then addVehicleDebug(scripts[hash(x,y,1)%#scripts+1],IsoDirections[a[4]],nil,target) end
 elseif a[1]=='F' then
  local md=sq:getModData();if md.LCL_farmAnimals then return end
  for i=1,2 do local target=getCell():getGridSquare(x+i,y+2,0);if not target or not target:getModData().LCL_done then return false end end
  md.LCL_farmAnimals=true
  for i=1,2 do local target=getCell():getGridSquare(x+i,y+2,0);if target and target:isFree(false) then K.animal(a[6]=='istr_sheep' and 'ewe' or 'hen',target) end end
 end
end
function K.population(cx,cy,state,options,player)
 local key=cx..'_'..cy;if state.population[key] then return end
 local x,y=cx*8+4,cy*8+4
 if math.max(math.abs(x-C.spawnX),math.abs(y-C.spawnY))<options.CalmRadius then state.population[key]=true;return end
 local threshold=({0,5,18,45})[options.Zombies]
 if hash(cx,cy,0)%100>=threshold then state.population[key]=true;return end
 if math.abs(x-player:getX())<24 and math.abs(y-player:getY())<24 then return end
 local sq=getCell():getGridSquare(x,y,0)
 if sq and sq:isFree(false) and not sq:isCanSee(0) then
  state.population[key]=true
  local number=options.Zombies==2 and (hash(cx,cy,1)%9==0 and 3 or 1) or options.Zombies==3 and 2 or 4
  addZombiesInOutfit(x,y,0,number,nil,50)
 end
end
return K
