AIG = AIG or {}
-- Each native tree is one trunk square. Larger native feature groups put the
-- trunk away from the candidate square, bypassing the generator's spacing and
-- road exclusions. Extract their trunk sprites and keep the actual tree sizes.
local function roots(value,out)
    if type(value)=="string" then
        if string.sub(value,1,1)~="$" then out[#out+1]=value end
    elseif type(value)=="table" then for _,v in ipairs(value) do roots(v,out) end end
end
function AIG.forestPool(speciesList,weights)
    local pool={}
    local function add(feature,weight)
        if weight<=0 then return end
        local sprites={};roots(feature,sprites);assert(#sprites>0,"Empty native tree feature")
        pool[#pool+1]={f={main=sprites},p=weight/#speciesList}
    end
    for _,species in ipairs(speciesList) do
        local function feature(suffix) return assert(worldgen.features.TREE[species..suffix],"Missing native tree: "..species..suffix).main end
        local regular=feature("")
        add(feature("_sapling"),weights[1])
        add({regular[1]},weights[2]);add({regular[2]},weights[3])
        add(feature("_jumbo"),weights[4]);add(feature("_jumbo_xl"),weights[5]);add(feature("_jumbo_xxl"),weights[6])
    end
    return pool
end
