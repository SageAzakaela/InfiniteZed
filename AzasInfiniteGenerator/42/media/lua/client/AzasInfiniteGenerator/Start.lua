require "AzasInfiniteGenerator/Config"
local finishTicks=0
Events.OnTick.Add(function()
    finishTicks=finishTicks+1
    if finishTicks<60 then return end
    finishTicks=0
    if isClient() or isServer() or getWorld():getMap()~=AIG.map or not AzasInfiniteGenerator then return end
    AzasInfiniteGenerator.finishBuildings(getPlayer())
end)
Events.OnCreatePlayer.Add(function(index,player)
    if isClient() or isServer() or getWorld():getMap()~=AIG.map then return end
    local data=player:getModData()
    if (SandboxVars.AzasInfiniteGenerator or {}).HillStatus~=false then
        local status=AIG.hillStatus();print("[Aza Infinite World] "..status)
        player:Say(status)
    end
    if data.AIGStarted then return end
    data.AIGStarted=true
    if (SandboxVars.AzasInfiniteGenerator or {}).StarterKit~=false then
        for _,name in ipairs({"Base.KitchenKnife","Base.WaterBottle","Base.Matches","Base.Saw"}) do
            player:getInventory():AddItem(name)
        end
    end
end)
