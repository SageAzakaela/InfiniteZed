from pathlib import Path
import re,json
from building_catalog import vanilla_tiles,TILE_PROPERTIES

def build_palette(root,game):
    known,_=vanilla_tiles(game)
    text=(root/'assets/Infinit-Rules.txt').read_text(encoding='utf-8-sig')
    aliases={}
    for body in re.findall(r'alias\s*\{([^}]+)\}',text):
        name=re.search(r'name\s*=\s*(\w+)',body);tiles=re.search(r'tiles\s*=\s*\[([^]]*)\]',body)
        if name and tiles:aliases[name[1]]=tiles[1].split()
    def resolve(name,seen=()):
        if name in known:return [name]
        if name in seen or name not in aliases:raise ValueError('Unknown/non-vanilla palette reference: '+name)
        return [t for n in aliases[name] for t in resolve(n,seen+(name,))]
    names={'flowers':['flowers_orange','flowers_yellow','flowers_pinklow','flowers_purple'],
           'leaves':['leaves'],'twigs':['forestfloor_twigs'],'papers':['streettrash_papers'],
           'trash':['streettrash_bulk','streettrash_small'],'cracks':['street_cracks_small','street_cracks_med'],
           'blood':['blood_splatters'],'sprouts':['forestfloor_sprouts'],
           'road_dirt':['dirt'],'road_gravel':['lightgravel'],'road_asphalt':['street'],'road_dark':['street2']}
    pools={k:list(dict.fromkeys(t for name in v for t in resolve(name))) for k,v in names.items()}
    ground=[]
    for name in ['darkgrass','medgrass','lightgrass','dirt','dirtgrass','sand','lightgravel','street','street2']:
        ground.extend(resolve(name))
    # Curated vanilla palette. Only base floor tiles, never blend-edge overlays.
    ground=list(dict.fromkeys(ground))
    # The base game's erosion sheets: cracks use W/N/NW columns in groups of
    # nine; summer vines use W/N/NW pairs, stage two (no unsupported upper half).
    pools['ruin_grass']=[f'blends_grassoverlays_01_{i}' for i in range(6)]
    pools['ruin_dirt']=[f'vegetation_groundcover_01_{i}' for i in (0,1,2)]
    for face,col in [('n',3),('w',0),('nw',6)]:
        pools['ruin_cracks_'+face]=[f'd_wallcracks_1_{row*9+col+variant}' for row in range(2,8) for variant in range(3)]
    for face,col in [('n',2),('w',0),('nw',4)]:
        pools['ruin_vines_'+face]=[f'f_wallvines_1_{36+col+i}' for i in range(2)]
    for sprites in pools.values():
        if any(sprite not in known for sprite in sprites):raise ValueError('Non-vanilla ruin decoration')
    faces={}
    for sprite,props in TILE_PROPERTIES.items():
        north=any(key in props for key in ('WallN','WallNW','WindowN','DoorWallN','cutN'))
        west=any(key in props for key in ('WallW','WallNW','WindowW','DoorWallW','cutW'))
        if north or west:faces[sprite]=(1 if north else 0)+(2 if west else 0)
    data={'pools':pools,'groundTiles':ground,'wallFaces':faces}
    lua='AIG = AIG or {}\nIW.groundTiles = '+ '{'+','.join(json.dumps(n) for n in ground)+'}\n'
    (root/'42/media/lua/shared/AzasInfiniteGenerator/Palette.lua').write_text(lua,encoding='utf-8')
    return data
