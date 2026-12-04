require "AzasInfiniteGenerator/Config"
require "AzasInfiniteGenerator/Forest"
if isClient() or isServer() then error("Aza Infinite World currently supports single player only.") end
if not AIG.configure() then error(AIG.error or "Aza Infinite World requires ZombieBuddy and approval of AzasInfiniteGenerator.jar. Return to the menu and enable them.") end
local s=SandboxVars.AzasInfiniteGenerator or {}
if s.Revision and s.Revision~=1 and s.Revision~=2 then error("Unsupported Aza Infinite World generation revision") end
WorldGenParams.INSTANCE:setSeedString(s.Seed or "Azakaela's wilderness")
local function copy(t)
    if type(t)~="table" then return t end
    local o={};for k,v in pairs(t) do o[k]=copy(v) end;return o
end
local function biome(name,source,trees,plants,ground)
    local b=copy(worldgen.biomes[source]);assert(b,"Missing installed B42 biome: "..source)
    b.parent=nil;b.params=b.params or {};b.params.generate=true
    b.params.zombies=(s.WildZombies or 0.001)
    if ground then b.features.GROUND={{f=worldgen.features.GROUND[ground],p=1}} end
    for _,f in ipairs(b.features.TREE or {}) do f.p=f.p*trees*(s.Trees or 1) end
    for _,f in ipairs(b.features.PLANT or {}) do f.p=math.min(0.9,f.p*plants*(s.Plants or 1)) end
    for _,f in ipairs(b.features.BUSH or {}) do f.p=math.min(0.6,f.p*(s.Bushes or 1)) end
    b.features.ORE={{f=worldgen.features.ORE.boulders,p=0.007*(s.Rocks or 1)}}
    worldgen.biomes_override[name]=b
    return b
end
worldgen.biomes_override={}
biome("aig_pine","pine_forest",1,1)
biome("aig_birch","birch_forest",1,1)
biome("aig_maple","oak_forest",1,1)
biome("aig_meadow","grass_plain",0,1)
biome("aig_flowers","flower_plain",0,1.5)
biome("aig_overgrown","oak_forest",1.2,2)
biome("aig_wetland","grass_plain",0,1.6,"dark_grass")
biome("aig_scrub","grass_plain",0,0.3,"dirt_grass")
local water=biome("aig_water","water",0,0);water.features.ORE=nil;water.params.zombies=0
local sand=biome("aig_sand","water",0,0,"sand");sand.features.ORE=nil;sand.params.zombies=0
local road=biome("aig_road","water",0,0,"dirt");road.features.ORE=nil;road.params.zombies=0
local clearing=biome("aig_clearing","grass_plain",0,.12);clearing.features.BUSH=nil;clearing.features.ORE=nil;clearing.params.zombies=0
if s.Revision~=1 then
    local grounds={"dark_grass","medium_grass","light_grass","dirt","sand","dirt_grass"}
    local families={{"pine","holly","hemlock"},{"birch","silverbell","redbud"},{"maple","linden","yellowwood"}}
    local weights={}
    for n in string.gmatch(AzasInfiniteGenerator.forestWeights(),"([^;]+);") do weights[#weights+1]=assert(tonumber(n)) end
    assert(#weights==6,"Forest size settings require the matching Wilderness Java mod. Restart after updating.")
    local pools={};for i,family in ipairs(families) do pools[i]=AIG.forestPool(family,weights) end
    local sources={"pine_forest","birch_forest","oak_forest"}
    local density={[0]=0,.16,0,.45,.7,.92,0}
    local grass={[0]=.02,.15,.45,.35,.45,.5,.4}
    for gi,ground in ipairs(grounds) do
        for vegetation=0,6 do
            for family=0,2 do
                local b=biome("aig2_"..gi.."_"..vegetation.."_"..family,sources[family+1],0,0,ground)
                -- Tree categories share one bounded probability budget. Native jumbo
                -- categories used to multiply the crowding by species and size.
                b.features.TREE={};b.params.subbiomes=nil
                local total=math.min(.98,density[vegetation]*(s.Trees or 1))
                for _,entry in ipairs(pools[family+1]) do
                    if total>0 then b.features.TREE[#b.features.TREE+1]={f=entry.f,p=entry.p*total} end
                end
                b.features.PLANT={};b.features.BUSH={}
                local function plant(name,p)
                    local feature=worldgen.features.PLANT[name]
                    if feature and p>0 then b.features.PLANT[#b.features.PLANT+1]={f=feature,p=math.min(.85,p)} end
                end
                local fertile=gi<=3
                local amount=(fertile and 1 or .25)*(s.Plants or 1)
                plant("grass_medium",grass[vegetation]*amount)
                plant("grass_high",grass[vegetation]*amount*.4)
                plant("generic_plant",.03*amount*(s.Flowers or 1))
                if vegetation>=3 and vegetation<=5 then plant("floor_leaves",.05*(s.Leaves or 1)) end
                local bush=worldgen.features.BUSH.bush_regular
                if bush and vegetation~=0 then b.features.BUSH={{f=bush,p=math.min(.4,(vegetation==6 and .13 or .008)*(s.Bushes or 1))}} end
                if not fertile then b.features.ORE={{f=worldgen.features.ORE.boulders,p=.003*(s.Rocks or 1)}} end
            end
        end
    end
end
-- B42 findFeature divides each weight by the total. A nonempty all-zero
-- list produces NaN and picks its first entry instead of spawning nothing.
-- Remove disabled choices, including the clearing and tree-free rev-2 bands.
for _,b in pairs(worldgen.biomes_override) do
    for kind,features in pairs(b.features) do
        local enabled={}
        for _,feature in ipairs(features) do
            if type(feature.p)~="number" or feature.p>0 then enabled[#enabled+1]=feature end
        end
        b.features[kind]=enabled
    end
end
-- Roads are selected by the same coordinate field as the preview, not a second RNG.
worldgen.roads={}
worldgen.static_modules={}
