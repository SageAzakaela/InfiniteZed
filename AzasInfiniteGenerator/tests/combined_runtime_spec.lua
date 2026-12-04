local function list(t)
 t=t or {};function t:size() return #self end;function t:get(i)return self[i+1]end
 function t:add(v)self[#self+1]=v end;return t
end
local tick=1791050000000;local speed=1;local files={};local writes={};local squares={};local created=0
local loaded={};local player={x=32771,y=32771,z=0}
function player:getX()return self.x end;function player:getY()return self.y end;function player:getZ()return self.z end;function player:isDead()return false end
local function squareKey(x,y,z)return x..':'..y..':'..z end
local function chunkKey(x,y)return math.floor(x/8)..'_'..math.floor(y/8)end
local function setArea(x,y)
 loaded={};for dx=-1,1 do for dy=-1,1 do loaded[(math.floor(x/8)+dx)..'_'..(math.floor(y/8)+dy)]=true end end
 player.x=x;player.y=y
end
local function obj(name)
 local md={};local sp={getName=function()return name end,getProperties=function()return {has=function()return false end}end}
 return {name=name,getModData=function()return md end,getSprite=function()return sp end,
  addToWorld=function()end,getContainerCount=function()return 0 end}
end
local function makeSquare(x,y,z)
 local md={};local objects=list();if z==0 then
  objects:add(obj('blends_natural_01_0'))
  if x%7==0 and y%5==0 then objects:add(obj('f_bushes_1_'..((x*8+y)%128))) end
 end
 local sq={x=x,y=y,z=z}
 function sq:getModData()return md end;function sq:getObjects()return objects end
 function sq:getX()return x end;function sq:getY()return y end;function sq:getZ()return z end
 function sq:RemoveTileObject(o)for i,v in ipairs(objects)do if v==o then table.remove(objects,i);break end end end
 function sq:RecalcAllWithNeighbours()end;function sq:getRoom()return nil end
 squares[squareKey(x,y,z)]=sq;return sq
end
local cell={}
function cell:getChunkForGridSquare(x,y,z)return loaded[chunkKey(x,y)] end
function cell:getGridSquare(x,y,z)if not loaded[chunkKey(x,y)]then return end;return squares[squareKey(x,y,z)] or z==0 and makeSquare(x,y,z)end
function cell:createNewGridSquare(x,y,z)return loaded[chunkKey(x,y)] and makeSquare(x,y,z)end
function cell:checkHaveRoof()end
function getCell()return cell end
function getWorld()return {getMap=function()return 'Aza Infinite World' end}end
function getCore()return {getVersionNumber=function()return '42.21.0' end}end
function getTimestampMs()return tick end
function getGameSpeed()return speed end;function setGameSpeed(v)speed=v end
function getSpecificPlayer()return player end
function isClient()return false end;function isServer()return false end
function instanceof()return false end
function getSprite(name)return {getName=function()return name end}end
function createTile(name,sq)sq:getObjects():add(obj(name));created=created+1 end
function ZombRand()return 123 end
function getFileReader() error('External file reads are forbidden in standalone town') end
function getFileWriter() error('External file writes are forbidden in standalone town') end
Events={OnGameStart={Add=function()end},OnTickEvenPaused={Add=function()end}}
local data={};ModData={getOrCreate=function()return data end};SandboxVars={AzasInfiniteGenerator=combinedDefaults}
local W=require 'AIGTown/World';local K=require 'AIGTown/Content'
local registrations,refreshes=0,0
W.register=function()registrations=registrations+1;coroutine.yield()end
W.refresh=function()refreshes=refreshes+1 end
W.forget=function()return true end
K.extra=function()end;K.population=function()end
require 'AzasInfiniteGenerator/Config'
local R=require 'AIGTown/Runtime'

local O=require 'AIGTown/Bridge'
-- Actual Java terrain ownership is called from these Lua plans and workers.
local function runUntilReady(limit)
 for i=1,limit or 16000 do tick=tick+16;R.onTick();if R.error then error(R.error) end;if not R.waiting then return end end
 error('Preparation did not finish')
end
assert(AzasInfiniteGenerator.townAt(32771,32771)==true,'Inside callback type '..type(AzasInfiniteGenerator.townAt(32771,32771)))
assert(AzasInfiniteGenerator.townAt(32760,32760)==false,'Outside callback type '..type(AzasInfiniteGenerator.townAt(32760,32760))..' value '..tostring(AzasInfiniteGenerator.townAt(32760,32760)))
setArea(32771,32771);R.onStart();assert(not R.error,R.error);assert(AzasInfiniteGenerator.townAt(32771,32771),'Reconfigured terrain lost spawn: '..tostring(data.terrainRecipe and data.terrainRecipe.Seed));runUntilReady()
assert(R.completed==4 and speed==1 and created>0,'Boundary spawn: chunks='..tostring(R.completed)..' speed='..tostring(speed)..' objects='..tostring(created)..' enabled='..tostring(R.enabled)..' skipped='..tostring(R.skippedBlocks))
assert(data.options.FloorsMin==1 and data.options.FloorsMax==2 and data.options.SettlementStyle==2,'Shared editor settings did not reach town planner')
local first=created
local private=cell:getGridSquare(32771,32771,0);private:RemoveTileObject(private:getObjects():get(0));private:getObjects():add(obj('player_private_item'))
R.onStart();runUntilReady();assert(created==first and private:getObjects():get(0).name=='player_private_item','Reload changed completed town')
assert(data.terrainRecipe and data.terrainRecipe.TownShape==2 and data.terrainRecipe.RoadEarthworks,'New world did not freeze its construction recipe')
SandboxVars.AzasInfiniteGenerator.TownShape=1;SandboxVars.AzasInfiniteGenerator.RoadEarthworks=false
R.onStart();runUntilReady()
assert(string.find(configuredRules,'TownShape=2',1,true) and string.find(configuredRules,'RoadEarthworks=true',1,true),'Reload adopted changed Sandbox defaults')
SandboxVars.AzasInfiniteGenerator.TownShape=2;SandboxVars.AzasInfiniteGenerator.RoadEarthworks=true
setArea(33180,33180);runUntilReady();assert(created==first and speed==1,'Wilderness must not wait for or receive Lua town construction')
setArea(32768+1536*4+24,32768+1536*3+24);runUntilReady()
assert(created>first and R.completed==9,'Distant town did not build');local distant=created
setArea(32771,32771);runUntilReady();assert(created==distant,'Revisit rebuilt geometry')
-- Reproduce an unrelated object in a fresh distant town block.
local x,y=32768+1536+24,32768+1536+24
setArea(x,y);local conflict=makeSquare(x,y,0);conflict:getObjects():add(obj('crafted_02_86'))
local logs=0;local originalPrint=print
function print(value)if string.find(tostring(value),'Skipped block at',1,true) then logs=logs+1 end;originalPrint(value)end
runUntilReady();assert(not R.error and R.skippedBlocks==1 and logs==1 and speed==1,'Local conflict froze the combined world')
assert(conflict:getObjects():size()==2 and conflict:getObjects():get(1).name=='crafted_02_86','Conflicting object was changed')
assert(string.find(R.warning,'crafted_02_86',1,true),'Warning lost object name')
local after=created;R.onStart();runUntilReady();assert(R.skippedBlocks==1 and logs==1 and created==after,'Skipped block retried after reload')
setArea(x+16,y+16);runUntilReady();assert(created==after,'Queued sibling chunks rebuilt skipped block')
setArea(32768+1536*2+24,32768+1536*2+24);runUntilReady();assert(created>after,'One bad block stopped another town')
-- Editor preflight rejects impossible heights and size/room combinations.
local bad={};for k,v in pairs(combinedDefaults)do bad[k]=v end;bad.Town_FloorsMin=20;bad.Town_FloorsMax=29;bad.Town_StoreyHeight=3
assert(not pcall(O.validate,bad),'Impossible floor count accepted')
bad={};for k,v in pairs(combinedDefaults)do bad[k]=v end;bad.Town_BlockMin=56;bad.Town_BlockMax=56;bad.Town_WidthMin=64;bad.Town_WidthMax=64;bad.Town_LotsMin=12;bad.Town_LotsMax=12
assert(not pcall(O.validate,bad),'Impossible block accepted')
local options=O.validate(combinedDefaults)
assert(O.validate(combinedDefaults).Seed==options.Seed,'Town seed changed')
local G=require 'AIGTown/Planner';local g=G.new(options)
for _,p in ipairs({{32771,32771},{33180,33180},{38936,37400},{x,y}})do
 local q=g:locate(math.floor(p[1]/8),math.floor(p[2]/8));assert((q~=nil)==AzasInfiniteGenerator.townAt(p[1],p[2]),'Lua/native owner disagreement')
end
-- A failed finished-plan inspection must skip before registering/placing it,
-- without throwing through Kahlua's yielding coroutine stack.
local V=require 'AIGTown/Access';local inspect=V.block
V.block=function(p)p:add(0,0,0,'e_virginiapine_1_1');return inspect(p)end
local previousCreated,previousRegistered=created,registrations
setArea(32768+1536*3+24,32768+1536*2+24);runUntilReady()
assert(R.skippedBlocks==2 and not R.error and speed==1,'Access failure froze generation')
assert(created==previousCreated and registrations==previousRegistered,'Rejected plan was partly applied')
assert(string.find(R.warning,'Access check:',1,true),'Inspection reason lost')
V.block=inspect;R.onStart();runUntilReady()
assert(R.skippedBlocks==2 and created==previousCreated,'Rejected plan retried after reload')
setArea(32768+1536*4+24,32768+1536*2+24);runUntilReady();assert(created>previousCreated,'Access failure stopped later towns')
REPORT={boundarySpawn=true,wildernessUntouched=true,distantTown=true,reload=true,playerChanges=true,persistentSkip=true,logOnce=true,continueAfterSkip=true,invalidHeightsRejected=true,invalidBlockRejected=true,actualNativeOwnership=true,accessFailureBeforePlacement=true,accessSkipSurvivesReload=true,objects=created,liveGameplay=false}
print('PASS combined runtime: actual Java ownership, boundary preparation, wilderness passthrough, distant towns, saved recipes, player changes, persistent skip/log once, and preflight guards')

