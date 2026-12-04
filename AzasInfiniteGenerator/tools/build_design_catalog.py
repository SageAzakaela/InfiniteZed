"""Compile BuildingEd groups; trust only the installed vanilla tile definitions."""
from pathlib import Path
import json, re, hashlib
from building_catalog import vanilla_tiles, TILE_PROPERTIES, normalize_tile

FAMILIES = {
    'Beds': ['Furniture - Bedding'],
    'Seating': ['Furniture - Seating - Indoor'],
    'Tables': ['Furniture - Tables - High', 'Furniture - Tables - Low'],
    'Kitchen': ['Appliances - Cooking', 'Appliances - Refrigeration', 'Fixtures - Counters'],
    'Bathroom': ['Fixtures - Bathroom', 'Fixtures - Sinks'],
    'Storage': ['Furniture - Shelving', 'Furniture - Storage'],
    'Office': ['Location - Business - Office - Generic'],
    'Industry': ['Industry', 'Construction', 'Trash Containers'],
}

def import_groups(source, destination, game):
    known,_=vanilla_tiles(game)
    text=Path(source).read_text(encoding='utf-8-sig'); stack=[]; groups=[]; label=''
    # The source is a data tree, not executable code.
    pending=''; entry=None
    for line in text.splitlines():
        line=line.strip()
        if line in ('group','furniture','entry'): pending=line
        elif line=='{':
            stack.append(pending)
            if pending=='entry':entry={'tiles':[]}
        elif line=='}':
            if stack.pop()=='entry' and entry:
                family=next((k for k,v in FAMILIES.items() if label in v),None)
                tiles=entry['tiles']
                if family and tiles and len(tiles)<=6 and entry.get('orient') in ('N','W','E','S'):
                    if all(t[2] in known and 'IsMoveAble' in TILE_PROPERTIES[t[2]] and not any(p in TILE_PROPERTIES[t[2]] for p in ('attachedN','attachedW','WindowN','WindowW','WallN','WallW')) and float(TILE_PROPERTIES[t[2]].get('RenderYOffset','0'))==0 for t in tiles):
                        minx=min(t[0] for t in tiles);miny=min(t[1] for t in tiles)
                        tiles=[[x-minx,y-miny,s] for x,y,s in tiles]
                        if max(t[0] for t in tiles)<=3 and max(t[1] for t in tiles)<=3:
                            groups.append({'family':family,'sourceGroup':label,'orient':entry['orient'],'tiles':tiles})
                entry=None
        elif line.startswith('label = '):label=line[8:]
        elif entry is not None:
            if line.startswith('orient = '):entry['orient']=line[9:]
            else:
                m=re.fullmatch(r'(-?\d+),(-?\d+)\s*=\s*(\S+)',line)
                if m:entry['tiles'].append([int(m[1]),int(m[2]),normalize_tile(m[3])])
    result={'source':'B42 BuildingEd BuildingFurniture.txt','sha256':hashlib.sha256(Path(source).read_bytes()).hexdigest(),'families':list(FAMILIES),'groups':groups}
    Path(destination).write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print('Compiled furniture groups:',len(groups))

def build(root,game):
    known,_=vanilla_tiles(game)
    data=json.loads((root/'assets/DesignFurniture.json').read_text(encoding='utf-8'))
    for entry in data['groups']:
        if any(t[2] not in known for t in entry['tiles']):raise ValueError('Custom tile in authored furniture pool')
    structures={}
    def pair(name,prefix,keys,extra=None):
        result=[]
        for key in keys:
            choices=sorted((s for s,p in TILE_PROPERTIES.items() if s.startswith(prefix) and key in p and (extra is None or extra(p))),key=lambda s:int(s.rsplit('_',1)[1]))
            if not choices:raise ValueError('No vanilla '+name+' '+key)
            result.append(choices[0])
        structures[name]=result
    pair('wall','walls_exterior_wooden_01_',('WallN','WallW'))
    pair('frame','walls_exterior_wooden_01_',('DoorWallN','DoorWallW'))
    pair('windowWall','walls_exterior_wooden_01_',('WindowN','WindowW'))
    pair('door','fixtures_doors_01_',('doorN','doorW'))
    pair('window','fixtures_windows_01_',('windowN','windowW'),lambda p:'IsClosedState' in p)
    pair('log','carpentry_',('WallN','WallW'),lambda p:p.get('Material')=='Log')
    pair('fence','fencing_01_',('WallNTrans','WallWTrans'))
    structures['plank']=structures['wall']
    structures['floors']=['floors_interior_tilesandwood_01_40','floors_interior_tilesandwood_01_0','floors_exterior_street_01_0','floors_interior_tilesandwood_01_16']
    structures['roofFloor']=['roofs_01_22']
    pair('parapet','fencing_01_',('HoppableN','HoppableW'),lambda p:p.get('Material')=='Stone')
    # B42 BuildingEd 30-degree slopes: all four sides and matching peak tiles.
    used=set(range(6))|set(range(8,14))|set(range(16,22))|set(range(24,30))|set(range(96,102))|set(range(104,110))
    for i,material in enumerate(('01','02','10')):
        structures['roof'+str(i)]=[f'roofs_30_{material}_{n}' if n in used else '' for n in range(110)]
    caps=set(range(6))|set(range(8,14))|set(range(16,22))|set(range(24,30))|set(range(32,38))|set(range(40,46))
    structures['roofCaps']=[f'walls_exterior_roofs_30_06_{n}' if n in caps else '' for n in range(46)]
    if any(s and s not in known for v in structures.values() for s in v):raise ValueError('Unknown structure tile')
    data['structures']=structures
    return data
