"""Fail-closed TBX catalogue gate. Only base-game tile definitions are trusted.

An installed Workshop tilepack never makes a building eligible. Every tile in a
template is checked, including unused palette entries; one unknown tile excludes
the whole building. Rejected files remain in the source archive for inspection.
"""
from pathlib import Path
import hashlib
import json
import re
import xml.etree.ElementTree as ET
import io,struct

# Explicit base-game files, not a scan of enabled mods or arbitrary .tiles files.
VANILLA_DEFINITIONS = (
    "newtiledefinitions.tiles.txt",
    "tiledefinitions_erosion.tiles.txt",
    "jumbo_trees.tiles.txt",
    "jumbo_trees_big.tiles.txt",
    "tiledefinitions_noiseworks.patch.tiles.txt",
)
TILE = re.compile(r"^([A-Za-z0-9_&-]+)_(\d+)$")
DECLARATION = re.compile(r"// ([\w&-]+_\d+)\s+tile\s*\{")
SUPPORTED_TAGS = {"building", "tile_entry", "tile", "user_tiles", "used_tiles",
                  "used_furniture", "room", "floor", "object", "rooms", "tiles", "furniture", "entry", "properties", "property"}
TILE_PROPERTIES={}


def normalize_tile(value):
    match = TILE.fullmatch(value)
    if not match:
        raise ValueError("Unrecognized tile reference: " + value[:100])
    return f"{match[1]}_{int(match[2])}"


def vanilla_tiles(game):
    media = Path(game).resolve() / "media"
    if (media / "tile_definitions").is_dir(): media = media / "tile_definitions"
    known, sources = set(), {}
    for name in VANILLA_DEFINITIONS:
        path = media / name
        if not path.is_file():
            raise ValueError("Missing base-game tile definitions: " + name)
        raw = path.read_bytes()
        names = {normalize_tile(n) for n in DECLARATION.findall(raw.decode("utf-8-sig"))}
        if not names:
            raise ValueError("No tile definitions found in " + name)
        known.update(names)
        sources[name] = {"sha256": hashlib.sha256(raw).hexdigest(), "tiles": len(names)}
    # These stock definitions have no text companion. Overlay flowers and street
    # cracks live here; reading the binary avoids misclassifying them as mod tiles.
    for name in (*[n.removesuffix('.txt') for n in VANILLA_DEFINITIONS], 'tiledefinitions_overlays.tiles','tiledefinitions_b42chunkcaching.tiles'):
        raw=(media/name).read_bytes();stream=io.BytesIO(raw)
        def integer():return struct.unpack('<i',stream.read(4))[0]
        def line():return stream.readline().decode('utf-8').rstrip('\r\n')
        if stream.read(4)!=b'tdef' or integer()!=1:raise ValueError('Unsupported vanilla definition format: '+name)
        sheets=integer();names=set()
        for _ in range(sheets):
            sheet=line();line();integer();integer();integer();count=integer()
            if not 0<=count<=10000:raise ValueError('Invalid tile count')
            for tile in range(count):
                tile_name=sheet+'_'+str(tile);names.add(tile_name);properties={}
                for _ in range(integer()):
                    key=line();properties[key]=line()
                TILE_PROPERTIES.setdefault(tile_name,{}).update(properties)
        if stream.read():raise ValueError('Trailing tile-definition data: '+name)
        known.update(names);sources[name]={'sha256':hashlib.sha256(raw).hexdigest(),'tiles':len(names)}
    return frozenset(known), sources


def inspect_template(path, known):
    raw = Path(path).read_bytes()
    if len(raw) > 4_000_000 or b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper():
        raise ValueError("Unsupported XML declarations or oversized template")
    root = ET.fromstring(raw)
    if root.tag != "building" or root.get("version") not in ("2","3","4"):
        raise ValueError("Unsupported building format")
    unexpected = sorted({node.tag for node in root.iter()} - SUPPORTED_TAGS)
    if unexpected:
        raise ValueError("Unsupported template sections: " + ", ".join(unexpected))
    width, height = int(root.get("width", "0")), int(root.get("height", "0"))
    if not 1 <= width <= 128 or not 1 <= height <= 128:
        raise ValueError("Unsupported building dimensions")
    # These sections require a separate, explicit decoder before being admitted.
    # Do not mistake an unparsed furniture/layer payload for a vanilla building.
    for node in root.findall('user_tiles'):
        if any(t.tag!='tile' for t in node) or (node.text or '').strip():raise ValueError('Unparsed user_tiles payload')
    for node in root.findall('used_furniture'):
        if len(node) or any(not n.isdecimal() or int(n)>=len(root.findall('furniture')) for n in (node.text or '').split()):raise ValueError('Invalid furniture references')
    entries = root.findall("tile_entry")
    for node in root.findall("used_tiles"):
        indexes = (node.text or "").split()
        if len(node) or any(not i.isdecimal() or not 1 <= int(i) <= len(entries) for i in indexes):
            raise ValueError("Invalid used_tiles palette references")
    referenced = set()
    for node in root.iter():
        if node.tag == "tile":
            if set(node.attrib) - {"enum", "tile", "offset", "x", "y", "name"}:
                raise ValueError("Unsupported tile attributes")
            if node.get("tile", ""):
                referenced.add(normalize_tile(node.get("tile")))
        # Catch direct sprite references outside the regular tile palette too.
        for key, value in node.attrib.items():
            if (key.lower()=="sprite" or node.tag=="tile" and key.lower()=="name") and TILE.fullmatch(value):
                referenced.add(normalize_tile(value))
            elif "tile" in key.lower() and value and not value.isdecimal():
                if node.tag == "tile" and key == "tile":
                    continue
                referenced.add(normalize_tile(value))
    if not referenced:
        raise ValueError("Template has no verifiable tile references")
    missing = sorted(referenced - known)
    return {
        "sha256": hashlib.sha256(raw).hexdigest(),
        "width": width, "height": height, "floors": len(root.findall("floor")),
        "tiles": sorted(referenced), "missingTiles": missing,
    }


def scan_catalog(source, game):
    source = Path(source).resolve()
    known, definitions = vanilla_tiles(game)
    accepted, excluded = [], []
    for path in sorted(source.rglob("*.tbx")):
        name = path.relative_to(source).as_posix()
        try:
            if not path.resolve().is_relative_to(source):
                raise ValueError("Template points outside catalogue")
            record = inspect_template(path, known)
            if record["missingTiles"]:
                excluded.append({"file": name, "reason": "Non-vanilla or unknown tiles",
                                 "missingTiles": record["missingTiles"]})
            else:
                accepted.append({"file": name, **record})
        except (ValueError, ET.ParseError, OSError) as error:
            excluded.append({"file": name, "reason": str(error)})
    return {"policy": "vanilla-only; reject entire template; no tile substitutions",
            "definitions": definitions, "accepted": accepted, "excluded": excluded}


def write_catalog(source, game, destination):
    report = scan_catalog(source, game)
    Path(destination).write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return report

