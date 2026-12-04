local C=require 'AIGTown/Config'
local B=require 'AIGTown/Bridge'
local O=require 'AIGTown/Options'
local G=require 'AIGTown/Planner'
local W=require 'AIGTown/World'
local K=require 'AIGTown/Content'
local F=require 'AIGTown/Recovery'
local R={enabled=false,completed=0,stage='Starting',error=nil}
local state,planner,resident,worker,workKey,workBlock,nextScan,queue,heldSpeed,lastFocus
local function key(x,y) return x..'_'..y end
local function active() return not isClient() and not isServer() and getWorld() and getWorld():getMap()==C.map end
local function fail(err)
 R.error=tostring(err);R.recovery=nil;R.stage='Town generation stopped';print('[Aza Infinite Generator] '..R.error)
end
local function skipMessage(entry)
 return 'Skipped block at '..entry.x..', '..entry.y..' ('..entry.w..' x '..entry.h..' tiles). '..entry.reason..' Left as-is; continuing other blocks.'
end
local function skipBlock(q,reason)
 if not q or not state or not state.skipped then fail(reason);return end
 if state.skipped[q.key] then return end
 local entry={x=q.x,y=q.y,w=q.w,h=q.h,reason=tostring(reason),stage=R.stage or 'Generating',chunk=workKey or '',time=getTimestampMs()}
 state.skipped[q.key]=entry;state.lastSkipped=q.key
 R.skippedBlocks=R.skippedBlocks+1;R.warning=skipMessage(entry);R.stage='Continuing around a skipped block'
 -- Keep any registered native rooms and existing terrain. Drop only the
 -- disposable Lua plan; normal eviction must not remove this block's rooms.
 resident[q.key]=nil
 print('[Aza Infinite Generator] '..R.warning..' Phase: '..entry.stage..'; section: '..entry.chunk)
end
local function blockFailure(reason) skipBlock(workBlock,reason) end
local function nativeCall(fn,...)
 -- Protect only operations that do not yield. Kahlua cannot safely yield
 -- through pcall or unwind an unprotected exception out of a worker.
 local ok,a,b=pcall(fn,...)
 if not ok then blockFailure(a);return false end
 return true,a,b
end
local function finishSquare(t)
 local sq=getCell():getGridSquare(t.x,t.y,t.z);if not sq then return false end
 W.supports(sq);K.stock(sq,state.options);return true
end
local function empty(t)
 for _ in pairs(t or {}) do return false end
 return true
end
local function canRecover()
 -- Even a partially built world must retain its original recipe. An empty
 -- table is the only state written by v0.10.0 when startup validation failed.
 return state and not state.revision and not state.options
  and empty(state.chunks) and empty(state.effects) and empty(state.population) and empty(state.skipped)
end
local function startWith(raw)
 local options=O.read(raw);local prepared=G.new(options)
 -- Commit the recipe only after every validation has succeeded.
 planner=prepared
 state.revision=C.revision;state.options=options;state.chunks=state.chunks or {};state.effects=state.effects or {};state.population=state.population or {}
 state.skipped=state.skipped or {};R.skippedBlocks=0
 for _ in pairs(state.skipped) do R.skippedBlocks=R.skippedBlocks+1 end
 local last=state.lastSkipped and state.skipped[state.lastSkipped]
 R.warning=last and skipMessage(last) or nil
 C.seed=options.Seed;C.itemsPerSlot=math.floor(12*options.Loot/100+.5)
 R.error=nil;R.recovery=nil;R.stage='Preparing your starting neighborhood'
 print('[Aza Infinite Generator] Standalone Lua generation active: '..options.Name)
end
function R.chooseRecovery(index)
 if not R.enabled or not active() or not R.error or not canRecover() then return false end
 local choice=R.recovery and R.recovery[index];if not choice then return false end
 local ok,err=pcall(startWith,choice.options)
 if not ok then fail(err);return false end
 -- Clicking Start explicitly resumes after preparation, including a save
 -- reopened at speed zero after the previous version's failed startup.
 heldSpeed=1;R.waiting=true
 print('[Aza Infinite Generator] Startup settings chosen: '..table.concat(choice.changes,'; '))
 return true
end
local function nearReady(player)
 local cx,cy=math.floor(player:getX()/8),math.floor(player:getY()/8)
 for dy=-1,1 do for dx=-1,1 do
  local x,y=cx+dx,cy+dy;local q=planner:locate(x,y)
  if q and not state.skipped[q.key] and (not W.loaded(x,y) or not state.chunks[key(x,y)] or not resident[q.key]) then return false end
 end end
 return true
end
local function gate(player)
 if R.error or not nearReady(player) then
  if heldSpeed==nil then heldSpeed=getGameSpeed();if heldSpeed==0 then heldSpeed=-1 end end
  setGameSpeed(0);R.waiting=true
 else
  if heldSpeed~=nil then
   local menu=MainScreen and MainScreen.instance
   if heldSpeed>0 and not (menu and menu:isVisible()) then setGameSpeed(heldSpeed) end
   heldSpeed=nil
  end
  R.waiting=false
 end
end
local function build(cx,cy,q)
 if state.skipped[q.key] then return end
 local plan=resident[q.key]
 if not plan then
  R.stage='Designing the neighborhood ahead'
  local problem;plan,problem=planner:build(q)
  if not plan then blockFailure(problem or 'The finished plan did not pass its access check');return end
  R.stage='Registering its rooms and buildings'
  local ready,message=W.register(plan)
  if ready==false then blockFailure(message);return end
  resident[q.key]=plan;if not nativeCall(W.refresh) then return end
 end
 local k=key(cx,cy)
 if state.chunks[k] and state.effects[k] then return end
 local chunk=assert(plan.chunks[key(cx,cy)],'No generated chunk inside its block')
 if not state.chunks[k] then
 R.stage='Building nearby streets and rooms'
 for _,t in ipairs(chunk.tiles) do
  local ok,ready,message=nativeCall(W.tile,plan,t.x,t.y,t.z,t.stack)
  if not ok then return end
  if not ready then if message then blockFailure(message) end;return end
  coroutine.yield()
 end
 if not W.loaded(cx,cy) then return end
 if not nativeCall(W.refresh) then return end
 R.stage='Adding supplies and neighborhood details'
 for _,t in ipairs(chunk.tiles) do
  local ok,ready=nativeCall(finishSquare,t);if not ok or not ready then return end
  coroutine.yield()
 end
 state.chunks[k]=true;R.completed=R.completed+1
 end
 -- Retry effects needing adjacent chunks without blocking construction there.
 local ready=true
 for _,a in ipairs(chunk.extras) do
  if not W.loaded(cx,cy) then return end
  local ok,available=nativeCall(K.extra,a,state.options);if not ok then return end
  if available==false then ready=false end
  coroutine.yield()
 end
 if ready then state.effects[k]=true end
end
local function scan(player)
 queue={};local cx,cy=math.floor(player:getX()/8),math.floor(player:getY()/8)
 for name,p in pairs(resident) do
  if math.max(p.x-player:getX(),player:getX()-p.x-p.w,p.y-player:getY(),player:getY()-p.y-p.h)>256 then
   local ok,forgotten=pcall(W.forget,p)
   if not ok then skipBlock({key=name,x=p.x,y=p.y,w=p.w,h=p.h},forgotten)
   elseif forgotten then resident[name]=nil end
   break
  end
 end
 for radius=0,12 do for dy=-radius,radius do for dx=-radius,radius do
  if math.max(math.abs(dx),math.abs(dy))==radius and W.loaded(cx+dx,cy+dy) then
   local x,y=cx+dx,cy+dy;local k=key(x,y);local q=planner:locate(x,y)
   if q and not state.skipped[q.key] then
    if not state.chunks[k] or not state.effects[k] or not resident[q.key] then queue[#queue+1]={cx=x,cy=y,q=q}
    elseif radius>=3 then
     local ok,err=pcall(K.population,x,y,state,state.options,player)
     if not ok then skipBlock(q,err) end
    end
   end
  end
 end end end
 lastFocus=key(cx,cy)
end
function R.onStart()
 R.enabled=false;R.error=nil;R.recovery=nil;R.warning=nil;R.skippedBlocks=0;R.completed=0;R.waiting=false;R.maxTickMs=nil;heldSpeed=nil;state=nil;planner=nil;resident={};worker=nil;workKey=nil;workBlock=nil;queue={};nextScan=0;lastFocus=nil
 if not active() then return end
 R.enabled=true
 local ok,err=pcall(function()
  local v=getCore():getVersionNumber()
  assert(string.match(v,'^42%.21') or string.match(v,'^42%.22'),'Requires Build 42.21 or 42.22')
  state=ModData.getOrCreate('AzakaelaAIGTown')
  if AIG and AIG.worldRecipe then
   local recipe=AIG.worldRecipe(SandboxVars.AzasInfiniteGenerator,state)
   assert(AIG.configure(recipe),AIG.error or 'Cannot restore saved terrain recipe')
   state.terrainRecipe=recipe
   if recipe.Towns~=true then R.enabled=false;R.stage="Wilderness";return end
  end
  assert(not state.revision or state.revision==C.revision,'This save uses the older town generator. Start a new Aza Infinite World save; your previous save is unchanged.')
  assert(AzasInfiniteGenerator and AzasInfiniteGenerator.townAt,'Enable ZombieBuddy and approve Aza Infinite Generator, then restart.')
  startWith(state.options or B.options(SandboxVars.AzasInfiniteGenerator))
 end)
 if not ok then
  fail(err)
  if canRecover() then
   local choices=F.choices(SandboxVars.AIGTown)
   if #choices>0 then R.recovery=choices;R.stage='Choose settings to start your town' end
  end
 end
end
function R.onTick()
 if not R.enabled or not active() then return end
 local player=getSpecificPlayer(0);if not player or player:isDead() then return end
 local started=getTimestampMs()
 local ok,err=pcall(function()
  local x,y=player:getX(),player:getY()
  assert(x>=C.minTile and y>=C.minTile and x<C.maxTile and y<C.maxTile,'You have reached this engine world boundary')
  gate(player);if R.error then return end
  if not worker then
   if started>=nextScan or lastFocus~=key(math.floor(x/8),math.floor(y/8)) then scan(player);nextScan=started+1000 end
   while #queue>0 and not worker do
    local q=table.remove(queue,1)
    if not state.skipped[q.q.key] and W.loaded(q.cx,q.cy) then workKey=key(q.cx,q.cy);workBlock=q.q;worker=coroutine.create(function()build(q.cx,q.cy,q.q)end) end
   end
  end
 end)
 if not ok then fail(err);gate(player);return end
 if R.error then return end
 -- Do not wrap coroutine.resume in pcall. Build 42's Kahlua can unwind into
 -- the parent coroutine on an error; an enclosing pcall then masks the real
 -- cause with "coroutine changed" and later tries to resume a dead worker.
 if worker then
  for i=1,C.tilesPerTick do
   if coroutine.status(worker)~='suspended' then
    blockFailure('The generation task ended unexpectedly.');worker=nil;workKey=nil;workBlock=nil;break
   end
   local worked,message,trace=coroutine.resume(worker)
   if not worked then
    blockFailure(message or 'Unknown error while building this section');worker=nil;workKey=nil;workBlock=nil
    if trace then print('[Aza Infinite Generator] '..tostring(trace)) end
    break
   end
   if coroutine.status(worker)=='dead' then worker=nil;workKey=nil;workBlock=nil;break end
   if getTimestampMs()-started>=C.budget then break end
  end
 else R.stage='Nearby neighborhoods are ready' end
 gate(player)
 R.maxTickMs=math.max(R.maxTickMs or 0,getTimestampMs()-started)
end
function R.status() return {enabled=R.enabled,waiting=R.waiting,error=R.error,recovery=R.recovery,warning=R.warning,skippedBlocks=R.skippedBlocks,stage=R.stage,completed=R.completed,active=workKey,maxTickMs=R.maxTickMs} end
Events.OnGameStart.Add(R.onStart)
Events.OnTickEvenPaused.Add(R.onTick)
AIGTown=R
return R
