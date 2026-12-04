local C=require 'AIGTown/Config'
-- Apply before population initialization. This separate map owns its initial
-- inhabitants; native wilderness density must not pile on top of quiet-town
-- spawning. Player-selected zombie behavior and difficulty remain in effect.
Events.OnInitWorld.Add(function()
 if isClient() or isServer() or getWorld():getMap()~=C.map then return end
 local options=getSandboxOptions()
 for name,value in pairs({Zombies=5,['ZombieConfig.PopulationMultiplier']=0,
  ['ZombieConfig.PopulationStartMultiplier']=0,['ZombieConfig.PopulationPeakMultiplier']=0,
  ['ZombieConfig.RespawnHours']=0,['ZombieConfig.RedistributeHours']=0,
  CarSpawnRate=1,ZoneStoryChance=1,SurvivorHouseChance=1,VehicleStoryChance=1}) do
  local opt=options:getOptionByName(name);if opt then opt:setValue(value) end
 end
 options:toLua()
end)
