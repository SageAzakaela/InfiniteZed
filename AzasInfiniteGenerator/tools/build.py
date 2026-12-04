"""Build Azakaela's original Java code and a small B42 blank-map package.
Dependencies are read locally, never bundled. Run from any directory.
"""
from pathlib import Path
import json,os,subprocess,zipfile,tempfile,struct,argparse,hashlib
root=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--game',type=Path,required=True);p.add_argument('--viewpoint',type=Path,help='Viewpoint.jar, required only for the optional Hills build');p.add_argument('--compiler',type=Path,required=True);p.add_argument('--test',action='store_true');p.add_argument('--core-only',action='store_true',help='Keep the unchanged Hills module binary')
a=p.parse_args();game=a.game.resolve()
if not a.core_only and not a.viewpoint:p.error('--viewpoint is required to build Hills')
from build_palette import build_palette
from build_design_catalog import build as build_design
# The former 48 reconstructed lots are archived outside the active mod source.
# No TBX, compiled layouts or old building provenance are shipped at runtime.
building_resources={}
print("Automatic ruin pool retired; no building templates bundled.")
building_resources['azasgenerator/palette.json']=json.dumps(build_palette(root,game)).encode('utf-8')
building_resources['azasgenerator/design.json']=json.dumps(build_design(root,game)).encode('utf-8')
building_resources['azasgenerator/options.json']=(root/'options.json').read_bytes()
opts=json.loads((root/'options.json').read_text(encoding='utf-8'))
lines=['VERSION = 1,'];tr=['Sandbox_EN = {','    Sandbox_AzasInfiniteGenerator = "Aza Infinite World",']
for page in sorted({row[7] for row in opts}):tr.append(f'    Sandbox_AIG{page.replace(chr(32), chr(95))} = "Generator - {page}",')
defaults=['AIG = AIG or {}','AIG.defaults = {']
for row in opts:
    name,kind,default,lo,hi,label,tip=row[:7];page=row[7]
    d=str(default).lower() if isinstance(default,bool) else str(default)
    lines.extend([f'option AzasInfiniteGenerator.{name}','{',f'    type = {kind},',f'    default = {d},',f'    page = AIG{page.replace(chr(32), chr(95))},',f'    translation = AzasInfiniteGenerator_{name},'])
    if kind=='enum':
        lines.append(f'    numValues = {hi},')
        for i,choice in enumerate(row[8],1):tr.append(f'    Sandbox_AzasInfiniteGenerator_{name}_option{i} = {json.dumps(choice)},')
    elif lo is not None:lines.extend([f'    min = {lo},',f'    max = {hi},'])
    lines.append('}')
    defaults.append(f'    {name} = {json.dumps(default)},')
    tr.extend([f'    Sandbox_AzasInfiniteGenerator_{name} = {json.dumps(label)},',f'    Sandbox_AzasInfiniteGenerator_{name}_tooltip = {json.dumps(tip)},'])
tr.append('}')
defaults.append('}')
defaults.append('AIG.optionKinds = {'+','.join(f'{row[0]}={json.dumps(row[1])}' for row in opts)+'}')
defaults.append('AIG.optionSchema = {')
for row in opts:
    data=dict(zip(('key','kind','default','min','max','label','tip','page'),row[:8]))
    if len(row)>8:data['choices']=row[8]
    def lua(value):
        if isinstance(value,list):return '{'+','.join(lua(v) for v in value)+'}'
        return json.dumps(value,ensure_ascii=False)
    defaults.append('    {'+','.join(key+'='+lua(value) for key,value in data.items() if value is not None)+'},')
defaults.append('}')
(root/'42/media/lua/shared/AzasInfiniteGenerator/Defaults.lua').write_text('\n'.join(defaults)+'\n',encoding='utf-8')
(root/'42/media/sandbox-options.txt').write_text('\n'.join(lines)+'\n',encoding='utf-8')
dest=root/'42/media/lua/shared/Translate/EN/Sandbox_EN.txt';dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text('\n'.join(tr)+'\n',encoding='utf-8')
maps=root/'42/media/maps/Aza Infinite World'
def ints(*v):return struct.pack('<'+'i'*len(v),*v)
# Truly empty squares are essential: a prepainted grass cell bypasses native
# genRandomChunk and would leave a 256x256 blank patch around the spawn.
header=b'LOTH'+ints(1,1)+b'blends_natural_01_0\n'+ints(8,8,0,0,0,0)+bytes(1024)
payload=ints(-1,64)
pack=b'LOTP'+ints(1,1024)+b''.join(ints(8204,len(payload)) for _ in range(1024))+payload
for cx,cy in ((0,0),(128,128),(250,250)):
    (maps/f'{cx}_{cy}.lotheader').write_bytes(header)
    (maps/f'world_{cx}_{cy}.lotpack').write_bytes(pack)
def compile_tree(source,destination,extra=(),resources=None):
    dependencies=[game/'projectzomboid.jar',game/'ZombieBuddy.jar',*([a.viewpoint.resolve()] if a.viewpoint else []),*extra]
    with tempfile.TemporaryDirectory(prefix='infinite-wilderness-') as tmp:
        out=Path(tmp)
        subprocess.run([str(game/'jre64/bin/java.exe'),'-jar',str(a.compiler.resolve()),'-17','-encoding','UTF-8','-classpath',os.pathsep.join(map(str,dependencies)),'-d',str(out),*[str(f) for f in sorted(source.rglob('*.java'))]],check=True)
        destination.parent.mkdir(parents=True,exist_ok=True)
        with zipfile.ZipFile(destination,'w',zipfile.ZIP_DEFLATED) as z:
            for f in sorted(out.rglob('*.class')):z.write(f,f.relative_to(out))
            for f in sorted(source.rglob('*.glsl')):z.write(f,f.relative_to(source))
            for name,raw in (resources or {}).items():z.writestr(name,raw)
        with zipfile.ZipFile(destination) as z:assert z.testzip() is None
core=root/'42/media/java/client/AzasInfiniteGenerator.jar'
compile_tree(root/'src',core,resources=building_resources)
hill=root/'extras/AzasInfiniteGeneratorHills'
if not a.core_only and (hill/'src').exists():compile_tree(hill/'src',hill/'42/media/java/client/AzasInfiniteGeneratorHills.jar',[core])
if a.test:
    deps=[game/'projectzomboid.jar',game/'ZombieBuddy.jar',core,*([a.viewpoint.resolve(),hill/'42/media/java/client/AzasInfiniteGeneratorHills.jar'] if a.viewpoint and not a.core_only else [])]
    with tempfile.TemporaryDirectory(prefix='wilderness-hooks-') as tmp:
        cp=os.pathsep.join(map(str,deps))
        subprocess.run([str(game/'jre64/bin/java.exe'),'-jar',str(a.compiler.resolve()),'-17','-classpath',cp,'-d',tmp,*map(str,(root/'tests/azasgenerator').glob('*.java'))],check=True)
        subprocess.run([str(game/'jre64/bin/java.exe'),'-cp',tmp+os.pathsep+cp,'azasgenerator.HookTest'],check=True)
print('Built Aza Infinite World and optional hills companion. No dependency binaries bundled.')

