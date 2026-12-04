require "AzasInfiniteGenerator/Defaults"
AIG.vegetationPresets={
    {"Young regrowth",{ForestAge=10,ForestAgeMix=35,TreeMinSize=1,TreeMaxSize=3,SaplingShare=.35,TreeLayout=2,TreeNeighbors=2,ForestPatchiness=.85,TreeSpacing=3}},
    {"Mixed woodland",{ForestAge=55,ForestAgeMix=85,TreeMinSize=1,TreeMaxSize=5,SaplingShare=.16,TreeLayout=2,TreeNeighbors=2,ForestPatchiness=.7,TreeSpacing=4}},
    {"Old-growth forest",{ForestAge=90,ForestAgeMix=40,TreeMinSize=3,TreeMaxSize=5,SaplingShare=.08,TreeLayout=2,TreeNeighbors=1,ForestPatchiness=.9,TreeSpacing=5}},
    {"Overgrown",{VegetationScale=50,VegetationOctaves=5,VegetationPersistence=.55,VegetationLacunarity=2,MixedWetness=.6,CoverBias=.1}},
    {"Rural",{VegetationScale=60,VegetationOctaves=4,VegetationPersistence=.52,VegetationLacunarity=2,MixedWetness=.5,CoverBias=-.08,TreeLayout=2,TreeNeighbors=2,ForestPatchiness=.7,TreeSpacing=4}},
    {"Suburban edges",{VegetationScale=70,VegetationOctaves=3,CoverBias=-.18,TreeLayout=2,TreeNeighbors=2,ForestPatchiness=.7,TreeSpacing=4}},
    {"Meadow",{VegetationScale=55,VegetationOctaves=4,VegetationPersistence=.48,VegetationLacunarity=2.1,MixedWetness=.6,Trees=.15,Flowers=2}},
    {"Marsh",{VegetationScale=35,VegetationOctaves=6,VegetationPersistence=.62,VegetationLacunarity=2.4,MixedWetness=.7,Bushes=1.5,Moisture=.6}},
    {"Rocky plateau",{VegetationScale=85,VegetationOctaves=3,VegetationPersistence=.44,VegetationLacunarity=1.9,MixedWetness=.35,RespectTerrain=false,CoverBias=-.25,Rocks=2}},
    {"Taiga",{VegetationScale=40,VegetationOctaves=7,VegetationPersistence=.58,VegetationLacunarity=2.3,MixedWetness=.55,Temperature=-1,CoverBias=.08}},
    {"Neon dune - vanilla plants",{VegetationScale=25,VegetationOctaves=2,VegetationPersistence=.35,VegetationLacunarity=1.6,RespectTerrain=false,VegetationMode=2,VegetationLayers="2|0.6|50|3|0.5|2|0|150|0;6|0.8|40|3|0.5|2|0|251|0",Trees=0}},
    {"Mystic swamp - vanilla plants",{VegetationScale=45,VegetationOctaves=5,VegetationPersistence=.65,VegetationLacunarity=2.5,RespectTerrain=false,MixedWetness=.8,Moisture=.8,Bushes=2}},
}
AIG.detailPresets={
    {"Pretty",{DetailFlowers=.03,DetailLeaves=.05,DetailPapers=.02}},
    {"Apocalyptic",{DetailTrash=.1,DetailPapers=.06,DetailBlood=.03,DetailCracks=.06,DetailDensity=1.2}},
    {"Very apocalyptic",{DetailTrash=.15,DetailBlood=.08,DetailCracks=.1,DetailDensity=1.5}},
    {"Overgrown",{DetailLeaves=.08,DetailTwigs=.06,DetailSprouts=.06}},
    {"Autumn",{DetailLeaves=.15,DetailTwigs=.04,DetailPapers=.015}},
}

table.insert(AIG.vegetationPresets,{"Ancient pine country",{ForestAge=95,ForestAgeMix=65,TreeMinSize=3,TreeMaxSize=5,SaplingShare=.06,TreeLayout=2,TreeNeighbors=1,ForestPatchiness=.9,TreeSpacing=5,Temperature=-.8,Trees=.9,Bushes=.4}})
table.insert(AIG.vegetationPresets,{"Scattered orchard",{ForestAge=70,ForestAgeMix=45,TreeMinSize=2,TreeMaxSize=4,SaplingShare=.08,TreeLayout=2,TreeNeighbors=1,ForestPatchiness=.9,TreeSpacing=5,Trees=.45,Temperature=.6,CoverBias=-.12,Plants=1.3}})
table.insert(AIG.detailPresets,{"Untouched",{DetailTrash=0,DetailPapers=0,DetailBlood=0,DetailCracks=0,DetailDensity=.6,DetailFlowers=.045,DetailSprouts=.04}})
table.insert(AIG.detailPresets,{"Forgotten roadside",{DetailTrash=.065,DetailPapers=.045,DetailCracks=.09,DetailTwigs=.05,DetailDensity=.85}})
table.insert(AIG.detailPresets,{"Almost bare",{DetailDensity=.15,DetailFlowers=.005,DetailSprouts=.005,DetailTrash=0,DetailPapers=0,DetailBlood=0}})
AIG.sectionPresets={
 Terrain={
  {"Classic bands",{}},
  {"Lake country",{Water=.30,DarkThreshold=.5,MediumThreshold=.72,TerrainScale=120,BeachWidth=2,SandThreshold=.96,Warp=18}},
  {"Scattered ponds",{Water=.42,DarkThreshold=.55,MediumThreshold=.74,LightThreshold=.85,SandThreshold=.96,TerrainScale=180,BeachWidth=1}},
  {"Dry earth",{Water=.08,TerrainScale=90,DarkThreshold=.2,MediumThreshold=.42,LightThreshold=.62,SandThreshold=.94,BeachWidth=1,Warp=16}},
  {"Broad green country",{Water=.16,TerrainScale=300,DarkThreshold=.5,MediumThreshold=.82,LightThreshold=.94,SandThreshold=1,Warp=36,WarpScale=256}},
  {"No lakes",{Water=0,BeachWidth=0,TerrainScale=100,SandThreshold=1}},
 },
 Vegetation=AIG.vegetationPresets,
 Roads={
  {"Branching backroads",{}},
  {"Contour footpaths",{RoadPlanner=2,RoadAngles=3,RoadMaxSlope=18,RoadSlopePenalty=8,RoadWidth=3,SideRoadWidth=1,HighwayCount=0,MajorCount=1,MainCount=2,SideCount=2}},
  {"Sparse tracks",{RoadSpacing=1024,RoadWidth=3,SideBranches=1,HighwayCount=0,MajorCount=0,MainCount=1,SideCount=1,RoadAngles=3}},
  {"Abandoned grid",{RoadStyle=2,RoadWidth=6,RoadSpacing=384,RoadBend=.1}},
  {"Winding lanes",{RoadAngles=3,RoadBend=.8,RoadSpacing=512,RoadMaxSlope=20,HighwayCount=0,MajorCount=1,MainCount=2,SideCount=2,SideBranches=3}},
  {"No wilderness roads",{Roads=false}},
 },
 Lots={
  {"Prepared building sites",{LotEarthworks=true,LotApron=3}},
  {"Wide site margins",{LotEarthworks=true,LotApron=6}},
  {"Original ground",{LotEarthworks=false}},
 },
 Details=AIG.detailPresets,
 Palette={
  {"Native variations",{}},
  {"Deep greens",{Floor1="blends_natural_01_21",Floor2="blends_natural_01_37",Floor3="blends_natural_01_53",RoadSurface=1}},
  {"Dry and dusty",{Floor1="blends_natural_01_80",Floor2="blends_natural_01_48",Floor3="blends_natural_01_85",Floor4="blends_natural_01_69",Floor5="blends_natural_01_5",RoadSurface=1}},
  {"Pale gravel",{Floor4="blends_street_01_53",Floor5="blends_natural_01_6",Floor6="blends_street_01_48",RoadSurface=2}},
  {"Old asphalt roads",{RoadSurface=3}},
  {"Dark paved roads",{RoadSurface=4}},
 },
 Hills={
  {"Level country",{Hills=0,HillModel=2}},
  {"Gentle Kentucky country",{HillModel=2,LocalTerrain=true,Hills=12,HillScale=320,HillContrast=1.4,HillRoughness=.12,HillRidges=.35,HillValleys=.45,HillMeander=.7}},
  {"Broad uplands",{HillModel=2,LocalTerrain=true,Hills=20,HillScale=512,HillContrast=1.5,HillRoughness=.2,HillRidges=.55,HillValleys=.5,HillMeander=.6}},
  {"Close rolling hills",{HillModel=2,LocalTerrain=true,Hills=10,HillScale=192,HillContrast=1.3,HillRoughness=.2,HillRidges=.3,HillValleys=.4,HillMeander=.7}},
  {"Appalachian ridges",{HillModel=2,Hills=72,HillScale=192,HillContrast=2.4,HillRoughness=.35,HillRidges=1,HillValleys=.8,HillMeander=.8}},
  {"Dramatic highlands",{HillModel=2,Hills=80,HillScale=192,HillContrast=2.8,HillRoughness=.5,HillRidges=.9,HillValleys=.85,HillMeander=.8}},
  {"Mountain country",{HillModel=2,Hills=96,HillScale=256,HillContrast=3,HillRoughness=.55,HillRidges=1,HillValleys=1,HillMeander=.9}},
  {"Soft valleys",{HillModel=2,LocalTerrain=true,Hills=16,HillScale=384,HillContrast=1.4,HillRoughness=.05,HillRidges=.2,HillValleys=.9,HillMeander=1}},
  {"Original hills",{LocalTerrain=false,HillModel=1,Hills=48,HillScale=128,HillContrast=2.1,HillRoughness=.3}},
 },
 Survival={
  {"Quiet exploration",{WildZombies=0,StarterKit=true}},
  {"Lonely survivor",{WildZombies=.0002,StarterKit=true}},
  {"Default wilderness",{WildZombies=.001,StarterKit=true}},
  {"Something in the trees",{WildZombies=.003,StarterKit=true}},
  {"Unprepared",{WildZombies=.001,StarterKit=false}},
  {"Hostile wilderness",{WildZombies=.005,StarterKit=false}},
 },
}
-- Rerolls are intentionally bounded. The resulting rules, not RNG state, are
-- saved in a preset, so a shared seed plus settings reproduces the same field.
function AIG.randomSection(group)
 local choices=AIG.sectionPresets[group];local source=choices[ZombRand(#choices)+1];local values={}
 for k,v in pairs(source[2]) do values[k]=v end
 local function number(k,lo,hi,step)
  values[k]=math.floor((lo+ZombRand(math.floor((hi-lo)/step+.5)+1)*step)/step+.5)*step
 end
 if group=="Terrain" then
  number("TerrainScale",48,300,4);number("Water",.04,.38,.01);values.LevelWater=true
  number("DarkThreshold",math.max(.42,values.Water),.56,.01);number("MediumThreshold",.66,.80,.01)
  number("LightThreshold",.81,.90,.01);number("SandThreshold",.92,1,.01)
  number("BeachWidth",0,3,1);number("Warp",4,40,1);number("WarpScale",64,256,8);number("Rotation",-180,180,5)
 elseif group=="Vegetation" then
  values.Vegetation=true;values.TreeLayout=2;number("TreeNeighbors",1,3,1);number("ForestPatchiness",.4,1,.05);number("ForestAge",10,95,5);number("ForestAgeMix",20,100,5)
  number("TreeMinSize",1,3,1);number("TreeMaxSize",math.max(3,values.TreeMinSize),5,1)
  number("SaplingShare",.02,.3,.01);number("TreeSpacing",3,5,1);number("Trees",.25,1.2,.05)
  number("VegetationScale",32,160,4);number("Plants",.4,1.5,.05);number("Bushes",.3,1.4,.05)
  number("Temperature",-.8,.8,.1);number("Moisture",-.6,.6,.1);number("VegetationOffsetX",-4000,4000,1)
 elseif group=="Roads" then
  values.Roads=true;values.RoadStyle=1;values.RoadPlanner=1;values.RoadFollowHills=true
  number("RoadSpacing",384,1024,64);number("RoadWidth",2,6,1);number("RoadAngles",1,3,1)
  number("RoadBend",.2,.8,.05);number("RoadMaxSlope",18,40,1);number("RoadSlopePenalty",4,10,.5)
  number("SideBranches",0,3,1);number("HighwayCount",0,1,1);number("MajorCount",0,2,1)
  number("MainCount",1,2,1);number("SideCount",1,2,1);number("RoadSeed",-100000,100000,1)
 elseif group=="Lots" then
  values.LotEarthworks=true;number("LotApron",1,8,1)
 elseif group=="Details" then
  values.Details=true;number("DetailDensity",.25,1.4,.05);number("DetailScale",24,112,4);number("DetailCluster",1,4,1)
  for _,key in ipairs({"DetailFlowers","DetailLeaves","DetailTwigs","DetailPapers","DetailTrash","DetailCracks","DetailSprouts"}) do number(key,.005,.08,.005) end
  number("DetailBlood",0,.015,.005)
 elseif group=="Palette" then
  local bases={16,32,48,64,0,80};local offsets={0,5,6,7}
  for i,base in ipairs(bases) do values["Floor"..i]=ZombRand(3)==0 and "" or "blends_natural_01_"..tostring(base+offsets[ZombRand(#offsets)+1]) end
  number("RoadSurface",1,4,1)
 elseif group=="Hills" then
  values.LocalTerrain=true;values.HillModel=2;number("HillRidges",.2,1,.05);number("HillValleys",.2,1,.05);number("HillMeander",.3,1,.05)
  number("Hills",8,24,2);number("HillScale",256,512,16);number("HillContrast",1.1,1.6,.1);number("HillRoughness",.05,.2,.05)
 elseif group=="Survival" then
  number("WildZombies",0,.004,.0001);values.StarterKit=ZombRand(2)==0
 end
 return {"Random "..string.lower(group),values}
end

AIG.sectionPresets["Towns"]={{"Defaults",{}}}
AIG.sectionPresets["Town lots"]={{"Defaults",{}}}
AIG.sectionPresets["Town buildings"]={{"Defaults",{}}}
AIG.sectionPresets["Town materials"]={{"Defaults",{}}}
AIG.sectionPresets["Town life"]={{"Defaults",{}}}
AIG.sectionPresets["Town wear"]={{"Defaults",{}}}
AIG.sectionPresets.Towns={{"Wilderness only",{Towns=false}},{"Experimental - Towns through wilderness",{Towns=true,TownFrequency=.7,TownSpacing=6,TownSizeMin=1,TownSizeMax=2,TownConnections=true}},{"Experimental - Small quiet villages",{Towns=true,TownFrequency=.4,TownSpacing=8,TownSizeMin=1,TownSizeMax=1,TownConnections=true}},{"Experimental - Broad town districts",{Towns=true,TownFrequency=1,TownSpacing=4,TownSizeMin=2,TownSizeMax=3,TownConnections=true}}}
AIG.sectionPresets["Town buildings"]={{"Small homes and separate shops",{}},{"Tall communal buildings",{Town_SettlementStyle=1,Town_WidthMin=12,Town_WidthMax=18,Town_DepthMin=18,Town_DepthMax=24,Town_FloorsMin=6,Town_FloorsMax=16,Town_StoreyHeight=1,Town_CommercialMin=1,Town_CommercialMax=3,Town_RoofLounges=100,Town_Penthouses=25}},{"Double-height houses",{Town_SettlementStyle=2,Town_WidthMin=12,Town_WidthMax=16,Town_DepthMin=16,Town_DepthMax=20,Town_FloorsMin=1,Town_FloorsMax=2,Town_StoreyHeight=2}}}
local oldRandom=AIG.randomSection
function AIG.randomSection(group)
 if group=="Towns" or string.sub(group,1,5)=="Town " then
  local profiles=AIG.sectionPresets[group];return profiles[ZombRand(#profiles)+1]
 end
 return oldRandom(group)
end
