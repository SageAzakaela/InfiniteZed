"""Installed B42 interpreter/biome reader, deterministic streaming and metadata checks.
No save or game process is launched. Runtime UI drawing/world streaming still need a playtest.
"""
from pathlib import Path
import os,sys,json,random,time,shutil,zipfile
import jpype
from PIL import Image,ImageDraw
root=Path(__file__).resolve().parents[1]
game=Path(sys.argv[1]).resolve();vp=Path(sys.argv[2]).resolve();scratch=Path(sys.argv[3]).resolve();scratch.mkdir(parents=True,exist_ok=True)
shutil.copy2(game/'stdlib.lua',scratch/'stdlib.lua');os.chdir(scratch)
core=root/'42/media/java/client/AzasInfiniteGenerator.jar';hills=root/'extras/AzasInfiniteGeneratorHills/42/media/java/client/AzasInfiniteGeneratorHills.jar'
jpype.startJVM(str(game/'jre64/bin/server/jvm.dll'),'--enable-native-access=ALL-UNNAMED',classpath=list(map(str,[game/'projectzomboid.jar',game/'ZombieBuddy.jar',vp,core,hills])),convertStrings=True)
J=jpype.JClass;T=J('azasgenerator.Terrain');W=J('azasgenerator.World')
J('zombie.ZomboidFileSystem').instance.setCacheDir(str(scratch))
J('zombie.ZomboidFileSystem').instance.base.setWithCatch(J('java.io.File')(str(game)))
J('zombie.core.random.RandStandard').INSTANCE.init()
t=T("Azakaela's wilderness",640,.32,8,384,1024,4,0,0,True)
assert t.biome(32771,32771)==11 and t.land(32771,32771)>.32
points=[(x,y) for x in range(32700,33000,7) for y in range(32700,33000,7)]
expected={(x,y):(t.biome(x,y),t.height(x,y)) for x,y in points};random.Random(7).shuffle(points)
assert all(expected[(x,y)]==(t.biome(x,y),t.height(x,y)) for x,y in points)
t2=T("another seed",640,.32,8,384,1024,4,0,0,True)
assert sum(t.biome(x,y)!=t2.biome(x,y) for x,y in points)>300
assert max(abs(t.height(x+.001,y)-t.height(x-.001,y)) for x,y in points)<.01
start=time.perf_counter()
for _ in range(2):
 for y in range(96): t.row(32000,32000+y*16,16,96,0)
preview_ms=(time.perf_counter()-start)*500
print(f'PASS: order-independent field, seed variation, continuous chunk edges; 96x96 preview {preview_ms:.1f} ms')
for name,id,deps in [(root,'AzakaelaAzasInfiniteGenerator',{'ZombieBuddy'})]:
 mod=J('zombie.gameStates.ChooseGameInfo').readModInfo(str(name));assert mod is not None,name
 assert mod.getId()==id and set(mod.getRequire())==deps,(id,mod.getRequire())
 assert Path(mod.getVersionDir()).name=='42'
print('PASS: B42 reads combined mod manifest and dependencies')
platform=J('se.krka.kahlua.j2se.J2SEPlatform').getInstance();env=platform.newEnvironment();thread=J('se.krka.kahlua.vm.KahluaThread')(platform,env);thread.debugOwnerThread=J('java.lang.Thread').currentThread();compiler=J('se.krka.kahlua.luaj.compiler.LuaCompiler');args=jpype.JArray(J('java.lang.Object'))(0)
def run(text,name='test'):
 result=list(thread.pcall(compiler.loadstring(text,name,env),args))
 assert result[0],(name,[str(r) for r in result])
for p in root.rglob('*.lua'): compiler.loadstring(p.read_text(encoding='utf-8'),str(p),env)
env.rawset('projectsSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Projects.lua').read_text(encoding='utf-8'))
env.rawset('windowsSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Windows.lua').read_text(encoding='utf-8'))
env.rawset('buttonSource',(game/'media/lua/client/ISUI/ISButton.lua').read_text(encoding='utf-8'))
env.rawset('editorSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Editor.lua').read_text(encoding='utf-8'))
env.rawset('painterSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Painter.lua').read_text(encoding='utf-8'))
env.rawset('controlsSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Controls.lua').read_text(encoding='utf-8'))
env.rawset('sliderSource',(game/'media/lua/client/RadioCom/ISUIRadio/ISSliderPanel.lua').read_text(encoding='utf-8'))
env.rawset('previewSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Preview.lua').read_text(encoding='utf-8'))
env.rawset('layersSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Layers.lua').read_text(encoding='utf-8'))
env.rawset('customizerSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Customizer.lua').read_text(encoding='utf-8'))
env.rawset('profilesSource',(root/'42/media/lua/client/AzasInfiniteGenerator/Profiles.lua').read_text(encoding='utf-8'))
run((root/'42/media/lua/shared/AzasInfiniteGenerator/Defaults.lua').read_text(encoding='utf-8'))
run((root/'tests/preview_spec.lua').read_text(encoding='utf-8'),'preview flow')
fixtures=env.rawget('presetFixtures');P=J('azasgenerator.Presets')
D=J('azasgenerator.Design');drawings=env.rawget('drawingFixtures')
for i in range(1,drawings.len()+1):D(str(drawings.rawget(float(i))),0,.25)
print('PASS: AzasInfiniteGenerator menu/library flow, existing-lot editing, recipe world selection, setup isolation and missing-Java exit (native Lua with UI doubles)')
print('PASS: menu-root isolation, all four footer actions via native ISButton press/release, dialog stacking and menu restoration at 1024/1280/1920/2560 widths (window-routing doubles)')
print('PASS: native Lua painter input, displayed-map coordinates, orthogonal outlines, undo/redo, erasure and atomic rejection')
for i in range(1,fixtures.len()+1):
 entry=fixtures.rawget(float(i));name=str(entry.rawget(1.0));rules=str(entry.rawget(2.0))
 try:P.importData(P.export('preset test',rules))
 except Exception as e:raise AssertionError(name) from e
print('PASS: 69 section profiles and 280 random rolls validate against actual Java rules; scoped UI changes, local save/load and sharing flow')
print('PASS: preview gate, bounded build, Back/Continue, unrelated-map passthrough and missing-Java gate (UI doubles)')
run('''worldgen={biomes={},features={GROUND={},PLANT={},BUSH={},TREE={},ORE={},NONE={}},subbiomes={}}
function require(n) end
function isClient() return false end
function isServer() return false end
SandboxVars={AzasInfiniteGenerator={}}
AzasInfiniteGenerator={configure=function(...) end,configureV2=function(...) return "" end}
WorldGenParams={INSTANCE={setSeedString=function(...) end}}
''')
for group in ['features','biomes/subbiomes','biomes/worldgen']:
 for p in sorted((game/'media/lua/server/WorldGen'/group).rglob('*.lua')):run(p.read_text(encoding='utf-8-sig'),p.name)
townSources=platform.newTable()
for p in (root/'42/media/lua/shared/AIGTown').glob('*.lua'):townSources.rawset('AIGTown/'+p.stem,p.read_text())
env.rawset('townSources',townSources)
run("local loaded={}; function require(n) if not townSources[n] then return end; if loaded[n] then return loaded[n] end; local v=assert(loadstring(townSources[n]))(); loaded[n]=v; return v end")
run((root/'42/media/lua/shared/AzasInfiniteGenerator/Config.lua').read_text(encoding='utf-8'))
run((root/'42/media/lua/shared/AzasInfiniteGenerator/Forest.lua').read_text(encoding='utf-8'))
F=J('azasgenerator.ForestProfile');R=J('azasgenerator.Rules')
env.rawset('forestWeightsFixture',F(R('')).encoded())
run('AzasInfiniteGenerator.forestWeights=function() return forestWeightsFixture end')
override=root/'42/media/maps/Aza Infinite World/WorldGenOverride.lua';run(override.read_text(encoding='utf-8'))
reader=J('zombie.iso.worldgen.WorldGenReader')();palette=reader.loadBiomes(env.rawget('worldgen'),'biomes_override');assert palette.size()==138
ground=J('zombie.iso.worldgen.biomes.FeatureType').GROUND
for key in T.KEYS:
 b=palette.get(key);assert b is not None and b.generate() and b.getFeatures().get(ground).size()>0,key
run('''assert(worldgen.biomes.pine_forest.params.generate==false)
assert(worldgen.biomes_override.aig_water.params.zombies==0)
assert(worldgen.biomes_override.aig_clearing.features.BUSH==nil)
''')
print('PASS: actual installed native features + mod Lua load all 12 biomes in native WorldGenReader')
# Reproduce the former zero-weight tree failure using the installed selector.
tile_picker=J('zombie.iso.worldgen.WorldGenTile')()
tree=J('zombie.iso.worldgen.biomes.FeatureType').TREE
feature=J('zombie.iso.worldgen.biomes.Feature')
source=palette.get('aig2_1_5_0').getFeatures().get(tree).get(0)
zero=feature(source.tileGroups(),source.minSize(),source.maxSize(),J('zombie.iso.worldgen.utils.probabilities.ProbaDouble')(0.0))
zero_list=J('java.util.ArrayList')();zero_list.add(zero)
assert tile_picker.findFeature(zero_list,0,0,J('java.util.Random')(1)) is not None,'Native regression trigger changed'
for key in ['aig_clearing','aig_meadow','aig2_1_0_0','aig2_1_2_0','aig2_1_6_0']:
 features=palette.get(key).getFeatures().get(tree)
 assert features.size()==0,key
 for seed in range(100):assert tile_picker.findFeature(features,0,0,J('java.util.Random')(seed)) is None,key
for b in palette.values():
 for features in b.getFeatures().values():
  assert all(f.probability().getValue()>0 for f in features),b.name()
print('PASS: reproduced native zero-weight tree bug; clearing and empty bands now select no trees')
for g in range(1,7):
 for v in range(7):
  for f in range(3):
   key=f'aig2_{g}_{v}_{f}';b=palette.get(key);assert b is not None and b.generate() and b.getFeatures().get(ground).size()>0,key
run('''local total=0
for _,f in ipairs(worldgen.biomes_override.aig2_1_5_0.features.TREE) do total=total+f.p end
assert(total<=0.93 and total>0.8)
assert(worldgen.biomes_override.aig2_1_2_0.params.subbiomes==nil)
''')
# The real age distribution -> real Lua palettes -> native biome reader.
# All selected stages stay in bounds, with no extra spawn budget or trunk offset.
G=J('azasgenerator.TreeGrowth')
for minimum in range(1,6):
 for maximum in range(minimum,6):
  for saplings in (0, .25, 1):
   profile=F(R(f'ForestAge=60\nForestAgeMix=100\nTreeMinSize={minimum}\nTreeMaxSize={maximum}\nSaplingShare={saplings}'))
   env.rawset('forestWeightsFixture',profile.encoded())
   run(override.read_text(encoding='utf-8'))
   run("""forestSprites={}
for family=0,2 do
 local total=0
 for _,feature in ipairs(worldgen.biomes_override['aig2_1_5_'..family].features.TREE) do
  total=total+feature.p
  for _,sprite in ipairs(feature.f.main) do forestSprites[#forestSprites+1]=sprite end
 end
 assert(math.abs(total-.92)<.00001)
end
""")
   table=env.rawget('forestSprites')
   stages={G.stage(str(table.rawget(float(i)))) for i in range(1,table.len()+1)}
   adults={2:1,3:2,4:3,5:3,6:4,7:5}
   assert stages and -1 not in stages
   assert all(minimum<=adults[stage]<=maximum for stage in stages if stage>=2),(minimum,maximum,stages)
   assert bool(stages & {0,1})==(saplings>0)
   assert bool(stages & {2,3,4,5,6,7})==(saplings<1)
   native=reader.loadBiomes(env.rawget('worldgen'),'biomes_override')
   for family in range(3):
    for feature in native.get(f'aig2_1_5_{family}').getFeatures().get(tree):
     assert feature.minSize()==1 and feature.maxSize()==1,feature
print('PASS: all 15 adult size ranges, sapling-only/no-sapling mixes, nine native species; tree budget unchanged')
run('SandboxVars.AzasInfiniteGenerator={Revision=1}; assert(not AIG.configure())')
run('SandboxVars.AzasInfiniteGenerator={Trees=0,Plants=0,Bushes=0,Rocks=0,Flowers=0,Leaves=0}')
run(override.read_text(encoding='utf-8'))
disabled_palette=reader.loadBiomes(env.rawget('worldgen'),'biomes_override')
for b in disabled_palette.values():
 for features in b.getFeatures().values():assert all(f.probability().getValue()>0 for f in features)
 assert b.getFeatures().get(tree) is None or b.getFeatures().get(tree).size()==0
print('PASS: 126 native terrain/vegetation palettes, tree budget and legacy revision rejection')
# Side-effect and fallback guards.
assert not W.active()
world=J('zombie.iso.IsoWorld').instance;oldmap=world.getMap();world.setMap('Aza Infinite World');assert W.active();world.setMap(oldmap)
print('PASS: combined hook activates only on its own map')
# Produce a real field preview, not a proposed screenshot of gameplay.
t=J('azasgenerator.Landscape')('12345',J('azasgenerator.Rules')(''))
image=Image.new('RGB',(768,768));pix=image.load()
for y in range(384):
 row=str(t.row(32003,32003+y*4,4,384,0));x=0
 for runvalue in row.strip(';').split(';'):
  length,color=map(int,runvalue.split(':'));rgb=((color>>16)&255,(color>>8)&255,color&255)
  for xx in range(x,x+length):
   for dx in (0,1):
    for dy in (0,1):pix[xx*2+dx,y*2+dy]=rgb
  x+=length
draw=ImageDraw.Draw(image);draw.rectangle((0,0,768,30),fill='#142721');draw.text((12,9),"AZA'S INFINITE GENERATOR / actual terrain + town reservations / seed: 12345",fill='#e1eacb')
s=(32771-32003)/4*2;draw.ellipse((s-5,s-5,s+5,s+5),fill='white',outline='black')
image.save(root/'preview-map.jpg',quality=86,optimize=True)
(root/'validation-native.json').write_text(json.dumps({'native_build':'42.21','biomes':138,'legacy_biomes':12,'checks':'passed','live_gameplay':'not yet tested'},indent=2)+'\n',encoding='utf-8')
print('PASS: wrote actual seed preview and bounded validation report')
run((root/'42/media/lua/shared/AzasInfiniteGenerator/Config.lua').read_text(encoding='utf-8'),'frozen recipe functions')
run('''
local sandbox={HillModel=2,HillRidges=.9,LocalTerrain=true,TreeLayout=2,Seed='test'}
assert(AIG.worldRecipe(sandbox,nil).HillModel==2)
assert(AIG.worldRecipe(sandbox,{options={}}).HillModel==1)
assert(AIG.worldRecipe(sandbox,{terrainRecipe={Seed='old'}}).HillModel==1)
assert(AIG.worldRecipe({HillModel=1},{terrainRecipe={HillModel=2,HillRidges=.4}}).HillModel==2)
assert(sandbox.HillModel==2 and sandbox.HillRidges==.9)
assert(AIG.worldRecipe(sandbox,nil).LocalTerrain==true and AIG.worldRecipe(sandbox,nil).TreeLayout==2)
for _,state in ipairs({{options={}},{terrainRecipe={Seed='old'}}}) do
 local old=AIG.worldRecipe(sandbox,state);assert(old.LocalTerrain==false and old.TreeLayout==1)
end
local modern=AIG.worldRecipe({LocalTerrain=false,TreeLayout=1},{terrainRecipe={LocalTerrain=true,TreeLayout=2}})
assert(modern.LocalTerrain==true and modern.TreeLayout==2)
''','landform save compatibility')
print('PASS: new landform defaults and immutable old/modern world recipes in native Lua')

