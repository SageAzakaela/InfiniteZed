AIG = AIG or {}
AIG.map = "Aza Infinite World"
function AIG.worldRecipe(values,state)
    local out={};for k,v in pairs(values or {}) do out[k]=v end
    if state and state.terrainRecipe then
        out={};for k,v in pairs(state.terrainRecipe) do out[k]=v end
    elseif state and state.options then
        -- Pre-recipe saves already froze town dimensions in their Lua options.
        -- Do not pair their old layout mode with a newly smaller Sandbox default.
        for k,v in pairs(state.options) do if k~='Name' and k~='Seed' then out['Town_'..k]=v end end
        -- Saves made before construction settings keep their original native
        -- ownership and road behaviour even if Sandbox adds new defaults.
        out.TownShape=1;out.RoadEarthworks=false;out.LotEarthworks=false
        out.HillModel=1;out.LocalTerrain=false;out.TreeLayout=1;out.Town_SpaceUse=1;out.Town_UtilityLines=1
        out.Town_FamilyLayouts=1;out.Town_SettlementStyle=1;out.Hamlets=false
    end
    if state and (state.terrainRecipe or state.options) then
        if out.Towns==nil then out.Towns=true end
        if out.Town_SettlementStyle==nil then out.Town_SettlementStyle=1 end
        if out.Town_FamilyLayouts==nil then out.Town_FamilyLayouts=1 end
        if out.Hamlets==nil then out.Hamlets=false end
        if out.HillModel==nil then out.HillModel=1 end
        if out.LocalTerrain==nil then out.LocalTerrain=false end
        if out.TreeLayout==nil then out.TreeLayout=1 end
        -- Absent fields in an older frozen recipe must not inherit new defaults.
        if out.TownLinkStyle==nil then out.TownLinkStyle=1 end
        if out.CompactTownReservations==nil then out.CompactTownReservations=false end
        if out.Town_ParcelVariation==nil then out.Town_ParcelVariation=0 end
        if out.Town_AccessCheck==nil then out.Town_AccessCheck=1 end
        for _,key in ipairs({'FarmLayout','Character','StreetPattern'}) do if out['Town_'..key]==nil then out['Town_'..key]=1 end end
        for _,key in ipairs({'CourtyardGroups','LandmarkEvery'}) do if out['Town_'..key]==nil then out['Town_'..key]=0 end end
        for _,key in ipairs({'Growth','Additions','MergeFarms','NatureTrails'}) do if out['Town_'..key]==nil then out['Town_'..key]=0 end end
        for _,key in ipairs({'Architecture','FarmVariety','LocalStories','RepairAccess','InteriorPolish','SpaceUse','UtilityLines'}) do if out['Town_'..key]==nil then out['Town_'..key]=1 end end
    end
    return out
end
function AIG.configure(values)
    local s = values or SandboxVars.AzasInfiniteGenerator or {}
    if not values and ModData and ModData.get then s=AIG.worldRecipe(s,ModData.get('AzakaelaAIGTown')) end
    if not AzasInfiniteGenerator then return false end
    AIG.error=nil
    local ok,err=true,nil
    if s.Towns==true then ok,err=pcall(require("AIGTown/Bridge").validate,s) end
    if not ok then AIG.error=tostring(err);return false end
    if s.Revision==1 then AIG.error="This combined generator requires terrain revision 2.";return false end
    if s.Revision~=1 then
        if not AzasInfiniteGenerator.configureV2 then AIG.error="The Java mod is older than these settings. Replace both mods and restart.";return false end
        local lines={}
        for key,value in pairs(s) do if key~="Seed" then lines[#lines+1]=key.."="..tostring(value) end end
        local message=AzasInfiniteGenerator.configureV2(s.Seed or "12345",table.concat(lines,"\n"))
        if message and message~="" then AIG.error=message;return false end
        return true
    end
    AzasInfiniteGenerator.configure(s.Seed or "Azakaela's wilderness",s.BiomeScale or 640,
        s.Water or 0.32,s.Hills or 8,s.HillScale or 384,s.RoadSpacing or 1024,
        s.RoadWidth or 4,s.Temperature or 0,s.Moisture or 0,s.Roads~=false)
    return true
end
function AIG.hillStatus()
    if AzasInfiniteGeneratorHills then return AzasInfiniteGeneratorHills.status() end
    return "Visible hills need Aza's Infinite Generator - Viewpoint Hills enabled, plus Viewpoint 3D. Movement and collision stay flat."
end
