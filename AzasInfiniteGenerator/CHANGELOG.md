# 0.15.0 - Wilderness by default

New worlds begin without generated towns, hamlets or town connections. Wilderness roads and editor drawings remain available. Choose Generate towns (experimental) to enable settlements. Existing frozen recipes retain their setting. Rebuilt the core against 42.22.2.

# 0.14.0 - A house can just be a house

- Default to smaller, purpose-specific homes and separate businesses, with occasional shop flats and independent community facilities.
- Give homes one kitchen, private bedrooms, realistic household service rooms, and household toilets. Keep businesses focused on one trade with matching stock rooms and loot.
- Use 6-10 lots, 10-14 by 12-18 interior footprints, and 1-2 floors by default. Remove automatic roof lounges and penthouses; keep explicit rooftop and balcony controls.
- Stop ordinary stairs at the highest occupied floor. Keep roof coverage, doorway access, usable furniture approaches and private rooms out of through-routes.
- Add building style, business share and shop-flat share controls; clarify which controls apply to communal layouts. Retain communal families and a compatible preset.
- Preserve old saved recipes, older preset defaults and pre-recipe town dimensions. No save files or existing placed buildings are modified.
- Validate purpose-specific buildings, complete neighborhoods, streaming, object conflicts, compact native/Lua boundaries, older families, editor controls and package contents. Native sprite gallery reviewed offline; live gameplay remains unverified.

# 0.13.1 - Complete freestanding shop shelves

- Correct the new family display aisles to use verified, matching native floor-standing bookcases. The broader shelf pool includes wall-mounted pieces that need a wall and must not be used in a freestanding aisle.
- Add a regression check for complete solid shelf objects; rerun 114 family buildings, four hamlets, three courtyard clusters and the native furniture tests. Refresh all preview geometry and native sprite cutaways.

This correction was found in the final offline visual review. In-game playtesting remains pending.

# 0.13.0 - Original homes and roadside hamlets

- Add original porch and corner shop house layouts with different floor plans, independent private-room access, continuous kitchen service walls and shared activity spaces.
- Furnish new retail rooms with supported checkouts and accessible display aisles before smaller wall items.
- Turn courtyard homes inward toward a shared garden and pavilion; retain each home's stairs and privacy.
- Add small settlements along existing connecting roads, with planted gaps and paths rather than a new street grid. Preserve native roads, drawn-building reservations and whole-block ownership.
- Add five shared editor/Sandbox controls for family mix, hamlets, frequency and target homes. Existing dimension, height, commercial and material controls still apply; difficult room constraints use the flexible layout.
- Preserve older recipes and generated geometry. Automatic reconstructed ruins remain retired. Reference buildings remain research-only.
- Add a separate local gallery of actual generated floors and native sprite cutaways.

Validation: 114 family buildings, four hamlets, three courtyards, 98 native site fixtures, furnishing/access/roof checks, native Java/Lua and editor regressions, streaming/reload and preserved player objects, identical frozen 0.12 geometry, and interactive gallery QA. Live gameplay remains unverified.

# 0.12.0 - Retire automatic ruins; study believable buildings

- Remove the 48 reconstructed wilderness templates and their runtime weathering pass. No automatic ruin plots, reserved pads or associated access roads remain, even with old Lots=true recipes.
- Remove 12 obsolete controls and eight ruin profiles; add three useful building-site profiles. 253 settings and 69 profiles remain. Old whole-world and Lots-section presets still import, discarding retired keys.
- Preserve drawn building footprints, site preparation, original communal towns and their wear controls. Existing saved world objects are not deleted.
- Begin a separate read-only building study: 1,444 TBX files, 982 byte-distinct references, 935 native-reference buildings, 5,358 room components and 42,616 furniture-group placements. Archive all source hashes and flag 47 references for closer review.
- Add a local searchable atlas with floor diagrams, intact furniture-group inspection, eight detailed case studies, measured room ranges and candidate design rules. The catalogue is not a new stamping pool or a runtime dependency.

Validation: native Java/Lua, old recipes, drawn building geometry, map persistence, editor controls, streaming/reload, research-parser regression checks and unchanged source hashes; browser interactions and four responsive widths. Live gameplay remains unverified.

# 0.11.0 - Shared interiors, supported utilities and responsive controls

- New **Shared spaces** recipe mode turns spare room slots into open communal areas, merges adjoining spaces and breaks up very wide public rooms. Enclosed-room counts and clear circulation routes are retained.
- Area-scaled, complete furniture groups occupy public-room centers: display aisles, conversation sets, shared desks, workbenches and dining tables. Usable sides and door/stair access remain protected.
- New **Supported spans** street utility mode removes stacked pole bases and dangling pylon fragments. Native lower wire variants meet single post caps; spans require two supports and an unobstructed corridor. An **Off** setting is also available.
- Settings and paint-tool sliders account for wrapped labels, range descriptions and font height. Separate tab/header rows, compact group selection, measured number entries and wrapping footer actions fix overlap. 265 shared editor/Sandbox settings.
- Frozen worlds and older imported recipes keep their earlier generation choices. Editor layout fixes work independently of world age.

Validation: native Lua furniture/access/streaming suites; 12 large-building fixtures, 30 clear/obstructed utility spans, 12 screen/font combinations, 74 profiles and three unchanged legacy block hashes. Offline layout/native-sprite diagnostics inspected. Live gameplay remains unverified.

# 0.10.0 - Gentle terrain and varied forest neighborhoods

- New recipes use gentler hills: relief 12 instead of 48, hill size 320 instead of 128, reduced contrast and fine detail. Normal countryside presets and random Hills rolls are gentler too; explicitly dramatic presets remain available.
- **Local roads and shallow lakes** surveys each road along its actual centerline. Isolated roadbeds are level across their width, with local blending at intersections and town approaches. They rise and fall along the route, with shoulders blended into nearby terrain. Off-road wilderness is no longer pulled onto the old coarse construction height grid.
- Lakes occupy shallow local basins with irregular shorelines and gentle banks. Each body has its own horizontal plane. Suitable gentle sites are preferred; steep portions beyond the shallow cut budget stay dry. Touching painted water strokes share a plane. Water crossings remain filled ground rather than bridges.
- **Forest layout: Forest neighborhoods** replaces minimum-distance exclusion bubbles for new recipes. Adjacent trunks are allowed; **Maximum tree neighbors** limits cardinal neighbors to 0-3, default 2. **Forest variation** changes coverage across regions and smaller groves. **Tree density** still controls native tree selection. Existing species, sizes, ages and single-trunk native tile groups are retained.
- 263 shared editor/Sandbox controls. Original tree spacing is retained under advanced Vegetation controls for legacy recipes. Old played worlds and imported recipes without these new modes keep their old rules. Select new modes in an editor design and start a new world to adopt them.

Validation: 136,934 local terrain checks; 52,559 forest checks; 63,050 shared-height GPU samples across old and new modes, 10,000 recenter comparisons, and 3,200 local water vertices. Native Lua, presets, streaming, shader checks and 24 legacy preview hashes passed. Diagnostic images show real generator data, not gameplay. Live playtesting remains pending. Movement and collision remain on Zomboid's flat grid.

# 0.9.0 - Ridges and valleys

- New **Landform style: Ridges and valleys** builds broad uplands, winding ridges and softer low corridors from a continuous regional field. Fine surface detail is reduced on valley floors. Soft contrast replaces hard clipping at the top and bottom of the natural height range.
- **Ridge strength**, **Valley depth** and **Landform meander** join the existing height, scale, contrast and roughness controls. There are now 259 shared editor/Sandbox settings. Hills presets include Gentle Kentucky country, Appalachian ridges, Soft valleys and an explicit Original hills preset.
- The preview, road survey, earthworks, level building sites, shared height maps and analytic 3D shader fallback use the selected model. Lakes retain their common horizontal plane. This is a procedural landform model, not a hydraulic erosion or river-flow simulation; hills remain visual and movement still uses the flat game grid.
- New editor recipes and new Sandbox worlds default to the new model. Missing model settings in old saved worlds, designs and presets resolve to Original hills. Reloading a played world keeps its frozen terrain recipe. Select the new model in an editor design before using it for a new world; updates do not reshape existing saves.

Validation: 21,739 landform checks; 77,766 new analytic CPU/GPU comparisons across six recipes; 1,776 water vertices; 31,525 shared height-map GPU samples plus 5,000 recenter comparisons; native UI/preset and world streaming checks; 24 unchanged old preview hashes. The extreme analytic shader fixture differs by at most 0.032 scene units; the close terrain uses shared uploaded heights. Offline comparison images show actual generated heights with exaggerated relief. Live appearance and long-session behavior remain untested.

# 0.8.0 - Clearer map previews

- Preview resolution now follows the available panel size, up to 768 pixels across, instead of stretching a fixed 96-by-96 sample grid. The visible world area, saved views and painting coordinates retain their original scale.
- Regional views average multiple samples and use smooth texture filtering. Thin roads receive a distance-based visibility pass so they do not disappear between samples. At one tile per pixel, all eight layers retain exact tile colors and sharp filtering. Trees remain a native-placement estimate.
- The footer reports tiles per image pixel. Zoom in to inspect actual road widths and individual tree slots. Terrain height, terrain colors, vegetation patterns and shorelines gain the same higher-resolution view.
- Background PNG exports use the same detailed renderer, up to 768 pixels per side. Export metadata includes the world span and correct tiles-per-pixel scale. Exports retain the recipe snapshot even while settings change.
- Bounded background work, cancellation, caching, and displayed-frame protection keep rapid changes from building a queue or moving the old image under the brush. Filtered texture padding prevents dark edge seams.

No world-generation rules, settings defaults or saved designs change in this release. Restart to load the updated Java module; existing editor designs can use the improved preview without creating a new world. Native texture, sampling, UI-coordinate and export tests pass. Live game UI appearance and performance still need playtesting.

# 0.7.0 — Interior polish

- Coordinated interiors replace random corner placement with inward-facing furniture and reserved working space. Beds have side access; desks have matching chairs; sofas face into the room; dining groups use dining-height tables and matching chairs. Native multi-tile beds, sofas, desks and workbenches remain complete assemblies.
- Kitchens use matching straight base cabinets, continuous appliance/sink runs, and a compact fallback for constrained rooms. Corner cabinets and unsupported upper cabinets are excluded from straight runs. Laundries use paired washers and dryers with folding counters where space allows. Music rooms place amplifiers on matching speaker cabinets.
- Wall lamps, paintings, posters, mirrors over sinks, bedside tables, plants and extra room-appropriate surface scenes add detail. Loose items only use surviving, unoccupied support surfaces; sinks and tills are excluded. Furniture, Decoration and Stories retain control over amounts.
- Each placement preserves connected door routes and the usable sides of existing furniture. Finished checks also verify furniture access. Repair moves preserve wall attachments or omit the entire obstructing group. Damaged groups lose all their pieces together; new surface scenes do not survive without their support.
- Patio paving now preserves the adjoining kitchen wall instead of replacing the entire tile stack in polished layouts.
- New worlds enable **Coordinated interiors** in Town life. The shared editor/Sandbox recipe now has 255 settings. Older saved recipes retain original interiors and generation order; existing world objects are not altered.

Checks cover 104 compact room fixtures, 64 complete buildings in four orientations, native sprite-grid completeness, wall/tabletop support, essential furnishings, usable sides, damaged furniture and scene placement. General access, growth, streaming, native UI/loading and Workshop package checks pass. Offline cutaways use real generated native tiles. In-game appearance and long-session behavior still require playtesting.

# 0.6.0 â€” Growing towns and connected places

- A town-center gradient favors denser blocks near the center and more farm space near the edge, within the configured lot-count bounds. Commercial rooms and housing remain mixed throughout.
- Suitable buildings can gain an attached single-storey workshop, studio or common room, creating L/T footprints with a real connecting door. Additions use spare parcel space and currently avoid balcony and fire-escape assemblies. Matching exterior doors, wall-mounted entry canopies and complete gabled roofs on wings and farm sheds add architectural consistency; main rooftop terraces remain accessible.
- Working farms can become grain fields or tree nurseries, with larger barns, tapered field edges and continuous service paths. Barley and wheat bring the native crop selection to ten. Compatible neighboring plots can join into larger farms, while retaining the original plot allocation and 512-crop cap per farm.
- Nature blocks can contain winding streams, lakeside trails, level plank crossings and connected clearings. Trees and flowers gather around clear walking routes. These are local features inside generated nature blocks, not a world-wide river network.
- Neighborhood notes connect actual places in the same block, giving the direction and world coordinates of a real entrance. Destinations without a planned entrance are excluded.
- Planned access repairs restore missing recorded doors, relocate or omit entire obstructing furniture assemblies, and open necessary tree/fence crossings. Every repair is checked again before placement. Unresolved blocks retain the existing persistent skip-and-log behavior; existing world objects are never repaired or replaced.
- Eight new Sandbox/editor controls bring the shared recipe to 254 settings. Older recipes disable the new structural features by default and retain their earlier layout. Start a fresh world for the new defaults.

Native Lua, Java, planning, streaming, recipe/UI and package checks pass. Offline previews show actual generated native tiles. Live appearance, navigation and long-session performance still need an in-game playtest.

# 0.5.0 â€” Farms and neighborhood character

- Working communal farms use large beds with one crop per bed, dirt service lanes, farm sheds, supply yards and gated pasture with shelter. Eight native crop types produce harvestable food and seed. Optional sheep or chickens use separate clear spawn spaces; troughs receive hay and water once. Crop row fullness is adjustable, with a 512-plant cap per farm.
- Neighborhoods coordinate shop uses, personal taste, mixed facade/floor palettes and activity scenes. Choose mixed neighborhoods or Artists, Gardeners, Makers, Musicians, Hosts or Readers. Eccentricity, consistency, communal space, greenery and maintenance are adjustable.
- Town streets can combine full-width main approaches, periodic through streets, narrow gravel lanes and walking lanes. All fit within the existing block grid; the original equal-width streets remain selectable.
- Larger lots can form paired or U-shaped courtyard groups with gazebos and stepped multistorey wings. Smaller suitable lots can use the existing private cottage court. Each wing keeps independent circulation; configured residential floors retain bedrooms when bedrooms are enabled.
- Six communal destinations provide galleries, seed libraries, repair halls, rehearsal halls, food halls and libraries, with fitting furnishings, supplies and short local notes. Activity scenes replace competing random scenes on the same surface. Their selection is independent of the farm interval.
- Twelve new controls bring the shared Sandbox/editor recipe to 246 settings. Older saves retain their original structural choices. New worlds receive the new defaults; nothing repaints an existing save.

Native Lua, planning, streaming, recipe/UI and packaging checks pass. Layout previews use actual generated geometry and installed native sprites. In-game appearance and long-session performance still need playtesting.

# 0.4.0 â€” Roads, lots and checked access

- New worlds use surveyed bends between fixed regional town approaches. Candidate routes score changes in relief and low, wet ground; construction still supplies continuous dry roadbeds. Junctions remain on the regional grid, and streets inside towns are unchanged.
- Lot frontage and depth vary within each block, with guaranteed minimum house space, full coverage and unchanged lot-count bounds. Rows can have different frontage divisions.
- Drawn buildings reserve only the whole blocks touched by their bounds plus clearance. Other blocks in the same cell remain available. This is block-level reservation, not arbitrary subdivision around an authored footprint.
- Finished building plans check openable doors, room access, staircase flights and landings, and balcony door access. Finished block checks verify entrances, alleys and connecting paths after decoration. Furnished patios remain valid.
- Failed access checks return a diagnostic before any part of that block is registered or placed. The existing persistent skip/log-once behavior continues generating elsewhere without unwinding a Lua coroutine.
- Five controls are exposed in World settings, Sandbox and saved designs: Roads between towns, Connecting road bend, Smaller drawn-building reservations, Lot size variation, and Check finished access.
- Old saves retain their street layout, reservation rules and parcel RNG sequence. Start a new world for the new defaults. Access inspection does not repair existing saves or certify game pathfinding.

Automated planning, native Lua, streaming and shared GPU surface checks pass. Live gameplay and long-session performance remain unverified.

# 0.3.0 â€” Visible hills

- Includes **Aza's Infinite Generator - Viewpoint Hills**, an optional companion for Viewpoint 3D. No external process or Python runtime is needed to play.
- Ground, objects, actors, vehicles, lights, shadows, camera and mouse picking use the shared visual surface, including constructed roads and level foundations.
- Town building interiors are planar; surrounding walks absorb the terrain transition. Building foundations remain visually level even for earlier saved recipes, without repainting their geometry.
- Terrain textures prepare asynchronously, reuse stable world-coordinate samples and reject cancelled or stale results. Distant terrain uses a coarser level of detail.
- The combined renderer has separate shader uniforms and map ownership from the original Infinite Wilderness module. Director's Cut compatibility is read-only and tested in both module load orders.
- Hills controls and status now explain the companion requirement. Physical movement and collision remain flat; normal isometric view remains flat.

Live gameplay verification is pending. Supported native Viewpoint shader packs are required; Iris/Minecraft packs remain unsupported.

# 0.2.0 â€” Town outlines and construction

- New towns use connected, irregular groups of whole blocks. Town outline and edge variation remain adjustable; the rectangular outline is available.
- Road construction prepares dry, clear roadbeds and shoulders, fills crossings, blends embankments and bounds the planned road grade. Painted roads stay continuous even with brush variation. Terrain routing can fall back to a constructed route.
- Optional lot preparation levels and clears pads, fills wet ground and blends aprons. Automatic plots protect road shoulders and neighboring buildings.
- Seven new settings are included in Sandbox, World settings and saved designs. The Road and Lot painter tools expose the corresponding preparation switches.
- World recipes persist across reloads. Earlier combined saves retain their existing town outlines and terrain behavior; completed blocks, player objects and skipped blocks remain preserved.
- Whole-block ownership is matched between the native terrain and Lua town planners, including Unicode seeds and map edges.

Construction affects the planning height field, ground cover, water and vegetation. The combined mod still has flat physical game terrain. Water crossings are filled ground, not bridges. Live gameplay verification remains pending.
