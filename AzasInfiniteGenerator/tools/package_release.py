from pathlib import Path as P
import shutil,sys,zipfile,hashlib,json
d=P(__file__).resolve().parents[1];out=P(sys.argv[1]).resolve();out.mkdir(parents=True,exist_ok=True)
stage=out/"AzasInfiniteGenerator-Workshop";mod=stage/"Contents"/"mods"/"AzasInfiniteGenerator"
if stage.exists():raise SystemExit("Choose an empty staging destination.")
for n in ("42","common"):shutil.copytree(d/n,mod/n)
shutil.copy2(d/"42/poster.png",stage/"preview.png")
desc="Explore a seeded wilderness of forests, lakes, clearings and roads. Shape the terrain with the built-in world editor and save your designs. Start a fresh single-player Custom Sandbox and choose Aza's Infinite Generator. Requires ZombieBuddy. Generate towns (experimental) is off by default. Enable it in World settings to try procedural settlements and interiors. Existing worlds retain their saved recipe. Created by Azakaela Redfire. If you share this mod or build on its code, please credit Azakaela Redfire and link back to the project."
(stage/"workshop.txt").write_text("version=1\ntitle=Aza's Infinite Generator\ndescription="+desc+"\ntags=Build 42;Map\nvisibility=public\n",encoding="utf8")
for n in ["README.md","CHANGELOG.md"]:shutil.copy2(d/n,stage/n)
with zipfile.ZipFile(out/"AzasInfiniteGenerator-0.15.0-Workshop.zip","w",zipfile.ZIP_DEFLATED) as z:
 for p in sorted(stage.rglob("*")):
  if p.is_file():z.write(p,"Azas Infinite Generator/"+p.relative_to(stage).as_posix())
with zipfile.ZipFile(out/"AzasInfiniteGenerator-0.15.0-Workshop.zip") as z:assert not z.testzip()
def path(p):return str(p).replace("\\","/")
(out/"publish.vdf").write_text('"workshopitem"\n{\n"appid" "108600"\n"publishedfileid" "0"\n"contentfolder" "'+path(stage/"Contents")+'"\n"previewfile" "'+path(stage/"preview.png")+'"\n"visibility" "0"\n"title" "Aza\'s Infinite Generator"\n"description" "'+desc+'"\n"changenote" "0.15.0 - Wilderness by default. Procedural towns are experimental and opt-in."\n}\n',encoding="utf8")
