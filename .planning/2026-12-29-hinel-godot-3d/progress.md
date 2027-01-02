# Progress Log — HINEL v1.10 (Godot 4.8 HD-2D Overhaul)

## Session: 2026-12-29 — Full Execution of HINEL v1.10 (Phases 0–5)

### Current Status
- **Version:** `1.10` (Major update from legacy web `0.10`)
- **Phase:** All Phases (0–5) → **complete**
- **Next:** Owner live playtest (`powershell -File scripts/play-godot.ps1`), visual/balance feedback, and deciding next increment (`1.11` small fix, `1.20` minor update, or `2.10` Chapter 2).
- **Plan ID:** `2026-12-29-hinel-godot-3d`

### Actions Taken
1. Installed **Godot Engine 4.8 Standard** (`4.8.stable.official.6b1d9928d`) via `winget` and added 27 curated skills (14 base + 13 Godot 4/3D) to `.agents/skills/`.
2. Synced all 8-bit character sprites, portraits, and sheets from `public/assets/` to `godot/assets/` via `scripts/sync-godot-assets.ps1` (preserving raw sheets in `docs/8bits visual/`).
3. Built pure deterministic simulation layer in GDScript (`godot/core/`, `godot/systems/`):
   - `Rng`, `ConditionEval`, `SaveManager` (v3 JSON with v1→v2→v3 migration, `GAME_VERSION="1.10"`).
   - `CortexDataset` (binary noisy + 3-cluster), `PrototypeClassifier`, `LogisticClassifier` (gradient descent + L2), `KMeansClusterer`, `CortexMetrics`, `CortexTrainer` (unified syntax modifiers in both sandbox and combat).
   - `CombatMath`, `SyntaxActions` (`split_bersih()`, `early_stop()`, `keys_of_regression()`), `RewardResolver`, `LevelingSystem`, `ShopSystem`, `TechniqueTree`, `CurriculumSystem`.
4. Authored complete **English Chapter 1 ("Beep Bop")** data in `godot/content/data/` (characters, 10 dialogues, 3 enemies, 3 techniques, 3 syntax fragments, 2 items, 6 Codex cards, curriculum) + `ContentDB` + `ContentValidator`.
5. Built 3D HD-2D world (`godot/world/`, `godot/actors/`, `godot/assets/shaders/`):
   - Nearest-neighbor `SpriteBillboard3D` 4-direction animated actors for Hinel Danka, HINEL-0, and Bob the Slayer.
   - 3 interconnected 3D zones: *Bengkel HINEL*, *Distrik Kuningan* (Bob, Marta's Scrap Shop, Exhausted Draftsman + hovering violet Negative Frontal shadow, East Cellar), and *Ruang Mental* (Scrap Hound drill, Syntax altar, flag-gated bridge to Shifter dais).
   - Damped HD-2D camera rig with deadzone, look-ahead, bounds clamping, and unscaled trauma screen shake.
6. Built full steampunk UI stack (`godot/ui/`): `SteampunkTheme`, real-time `ScatterPlotView`, `CortexWorkbenchUI`, VN-grade `DialogueBoxUI` (+ scrollable Backlog), `CodexNotebookUI` (*Hinel's Notebook*), `ShopMenuUI` (Scrap Shop + Insight Research Tree), `GalleryScreenUI` (+ full-sheet lightbox), `TitleScreenUI`, `HudOverlayUI`.
7. Built real-time 3D action + Tactical Slow-Mo ML combat (`godot/combat/`, `godot/actors/enemies/enemy_actor_3d.gd`): WASD/Dash i-frames, color-coded amber Seen / teal Unseen telegraphs, Data Shard pickups (+1 Compute), HINEL-0 accuracy-scaled bolts & shield, 3D ML hologram + Shifter cluster cores, `TimeController` (`0.1x` Slow-Mo + overlapping hit-stops), procedural SFX + Slow-Mo low-pass filter (`AudioManager`).
8. Added convenience scripts (`scripts/play-godot.ps1`, `scripts/run-godot-tests.ps1`).

### Verified Baseline (2026-12-29)
| Gate | Result | Status |
|---|---|---|
| `godot --headless --path godot --import` | exit 0 | pass |
| `check_godot_project.py godot` | 0 errors, 0 warnings (141 files) | pass |
| `check_scripts_compile.gd` | 57 scripts checked, 0 broken | pass |
| `compile_shaders.gd` | 8 shaders compiled cleanly | pass |
| `check_3d_scene.gd -- res://main.tscn` | 0 issues (current camera, 11 lights, ambient true) | pass |
| `content_validator.gd` | all schemas, refs, and reachability valid | pass |
| `run_tests.gd` (unit tests) | 42 passed, 0 failed | pass |
| `integration_runner.tscn` (E2E runtime) | 29 passed, 0 failed | pass |
| Forward+ Vulkan 1280×720 visual QA (`zone_shots.tscn`) | Bengkel, Distrik, Ruang Mental rendered & inspected | pass |
| Legacy web `npm test` | 5 files / 19 tests passed | pass |
| Legacy web `npm run build` | 94 modules built cleanly | pass |
| Legacy web `npm run validate-content` | Konten valid | pass |

## Session: 2026-12-29 — Visual Overhaul (Forward+ PBR, Multi-Part Props & 3-Point Lighting)
- Created `godot/assets/shaders/procedural_materials.gd` + 6 new spatial shaders (`wood_planks`, `brick_wall`, `brushed_metal`, `cobblestone`, `void_chalk_floor`, `circuit_ring`) + procedural `chalkboard_curriculum()` (loss curve + scatter/boundary) and `woven_rug()` ImageTextures.
- Created `godot/world/flicker_light.gd` and `godot/world/props/steampunk_props.gd` (multi-part ML Workbench + CRT + mini 3D hologram, octagonal Calibration Bay + rotating teal ring + curved patch cables, Save Station + open book + flickering lantern, arched Brass District door + porthole dusk spill, wall sconces, overhead chandelier, tool rack, pipe + crimson valve wheel, crate clusters, radial dust/steam GPUParticles3D).
- Overhauled `bengkel_hinel.tscn`, `distrik_kuningan.tscn`, and `ruang_mental.tscn` with Forward+ AgX, SSAO, SSIL, HDR Glow, Volumetric Fog, invisible south boundaries, and tightened Camera3D framing (FOV 40°, ~38° pitch).
- Visually QA'd all 3 zones on RTX 5060 Forward+ Vulkan and fixed stretched SphereMesh heights, radial dust/steam particles, chandelier/rafter clearance over chalkboard, and Distrik alley arch & monument sightline.

## Session: 2026-12-29 — Swarm: 3D Stylized Articulated Character Overhaul
- **Shared Toon & Outline Shaders**: Created `godot/assets/shaders/stylized_toon_char.gdshader` (3-step cel light(), `#2B1E33` core shadow + 45° halftone/cross-hatching, room-adaptive Fresnel rim, 10 FPS quantized `vertex_boil`) and `godot/assets/shaders/stylized_toon_outline.gdshader` (`cull_front` `#181014` inverted-hull `next_pass`).
- **Rig Base & `.glb` Pipeline**: Created `ToonCharMaterials` (`make_faceted_head_mesh`, `make_hair_spike_mesh`, `make_anime_face_texture`, `apply_toon_recursive`), `CharacterVisual3D` (`Pelvis -> Torso -> Head/Arms/Legs/CapeCoat/Accessories`, procedural idle/walk/dash+afterimage/recoil/banking + 8–12 FPS stepped mode), and `VisualRigSlot` (auto-loads `res://assets/models/<name>.glb` with toon shader applied). Fixed `SpriteBillboard3D` bottom 2px artifact via 131px `region_rect` trim.
- **Articulated 3D Characters & Bosses**: Built `RigHinelDanka`, `RigHinel0` (live Cortex-reactive glowing chest gauge + steam vents + blinking lens eye), `RigBobSlayer` (faceted patchwork hood, `#7A2E8E` violet eye, scrap machete), `RigNpcTownsfolk` (Marta & Exhausted Draftsman + stepped wraith), and upgraded `EnemyActor3D` + `ruang_mental.gd` (`scrap-hound`, `nf-syntax`, `nf-shifter` with 10 FPS stepped animation + vertex boil + Phase II burst/3-cluster split).
- **Verified Baseline**: `check_godot_project.py` 0 err / 0 warn (157 files), 64/64 scripts compile, 10/10 shaders compile, `check_3d_scene.gd` 0 problems, content valid, 42/42 unit tests, 29/29 E2E integration tests, legacy web 19/19 + build + validate-content green, and 7 Vulkan Forward+ screenshots visually inspected.

## Session Update — 2026-12-29 (v1.20 Minor Update: 3D Animated Expression Portraits + Full Humanizer Pass)
- Added 6-expression support (`neutral`, `smile`, `sad`, `worried`, `determined`, `surprised`) + animated talking mouth/eyes + blinking to `ToonCharMaterials`, `RigHinelDanka`, `RigHinel0`, `RigBobSlayer`, `RigNpcTownsfolk`, Syntax porcelain mask, and Shifter neural skull.
- Built reproducible 3D-to-2D portrait sprite sheet baker (`godot/tools/bake_3d_portraits.gd`, `godot/tools/bake_3d_portraits.tscn`, `scripts/bake-portraits.ps1`) and baked `1536x1536` (6 expressions x 6 frames at 256x256) sprite sheets into `godot/assets/portraits_3d/` for all 7 speakers.
- Built reusable `AnimatedPortraitUI` (`godot/ui/animated_portrait.gd`) and replaced all 8-bit portrait photos across `DialogueBoxUI` (with non-jumping `VC_CHARS_AFTER_SHAPING` typewriter + synced talking animation + hidden HUD bottom-left pill during dialogue), `TitleScreenUI`, and `GalleryScreenUI` (interactive 7-character expression & talking preview).
- Applied `/humanizer` across all 8 Godot content JSON files (`characters`, `dialogues`, `codex`, `curriculum`, `enemies`, `items`, `syntax`, `techniques`) plus UI/combat/progression copy, removing all em-dashes, AI contrast formulas, hollow aphorisms, and stock AI phrasing, while adding per-line `"expression"` tags across `dialogues.json`.
- Bumped Godot project & save version from `1.10` to `1.20`.
- Verified all gates green: `scripts/run-godot-tests.ps1` (0 static errors/warnings, 66/66 scripts, 10/10 shaders, 0 3D scene issues, ContentValidator valid, 56/56 unit tests, 30/30 integration tests), live Vulkan Forward+ screenshots verified, and legacy web (`npm test` 19/19, `npm run build`, `npm run validate-content`) untouched and passing.

## Session Update — 2026-12-29 (Diegetic Proximity Interaction + Steampunk HUD Polish)
- Removed all floor yellow `TorusMesh` debug rings (`InteractableProp`) and all permanent `Label3D` world labels across `bengkel_hinel.gd`, `distrik_kuningan.gd`, and `ruang_mental.gd`.
- Added soft Fresnel diegetic proximity rim highlight shader (`godot/assets/shaders/prop_highlight_rim.gdshader`) applied via `material_overlay` when Hinel enters an `InteractableProp` `Area3D`, plus screen-space `Camera3D.unproject_position()` Floating Prompt Pill (`[E] <Prop>`) with strict safe-area clamping against edges and HUD bars.
- Built `godot/ui/steampunk_panel.gd` (`#16110E` @ 0.88, `#C9A227` outer / `#4A3B2E` inner double-border, 4 brass corner rivets, `shadow_size = 8`), `godot/ui/cortex_status_led.gd` (Untrained grey / Balanced teal / Overfit blinking red), and `godot/ui/hud.tscn` with generous safe-area margins and smooth tweened HP/Compute bars.
- Verified live Vulkan Forward+ captures + full Godot & legacy web test gates green.

## Session Update — 2026-12-29 (Cross-Platform Step 1: Dual Graphics Profile & Runtime Scaling)
- Added `PlatformGraphics` autoload (`godot/autoload/platform_graphics.gd`) and `[shader_globals] is_mobile_tier` in `godot/project.godot`.
- Supports `Auto`, `PC Ultra (GPU)`, `PC High`, `Mobile Balanced`, `Mobile Lite`, and `Simulate Mobile Mode (Test)` with persisted settings (`user://graphics_settings.json`).
- Dynamically adapts `WorldEnvironment` (SDFGI/SSR/SSAO/SSIL/Volumetric Fog/AgX/HDR Glow vs exponential fog + compensated ambient), Camera Bokeh DoF, shadow atlas, OmniLight shadows, `GPUParticles3D` `amount_ratio`/collision, procedural texture resolution, and clutter LOD (`clutter_lod` group).
- Added `global uniform bool is_mobile_tier;` mobile fallback paths to 7 spatial shaders (`stylized_toon_char`, `stylized_toon_outline`, `wood_planks`, `brick_wall`, `cobblestone`, `brushed_metal`, `void_chalk_floor`).
- Added Graphics Tier dropdown & `Simulate Mobile Mode` toggle in Pause Menu (`godot/ui/hud_overlay.gd`) and integration assertions in `godot/tests/test_runtime_integration.gd`.

## Session Update — 2026-12-29 (Cross-Platform Step 2: Touch Controls & Responsive Safe-Area HUD)
- Created `godot/ui/touch_controls.gd` + `godot/ui/touch_controls.tscn` (`TouchControlsUI` CanvasLayer): Floating Steampunk Virtual Thumbstick (analog `move_up/down/left/right`, touch + PC mouse-test support), ergonomic thumb cluster (Attack, Dash, Shield hold, Tactical Slow-Mo `[0.1x]` tap toggle, and contextual Interact button visible only inside `InteractableProp` `Area3D`).
- Upgraded `HudOverlayUI` with `DisplayServer.get_display_safe_area()` inset clamping and automatic Mobile layout shift (moves HINEL-0 status plate beneath top-left zone chip so it never overlaps the bottom-left thumbstick).
- Upgraded `CortexWorkbenchUI` and `DialogueBoxUI` to automatically enforce `>= 48px` touch targets on sliders, syntax/item/choice/backlog buttons, and larger readable text in Mobile mode.
- Wired `TouchControlsUI` in `godot/main.gd` and verified in `godot/tests/test_runtime_integration.gd`.

## Session Update — 2026-12-29 (Cross-Platform Step 3: Save v4, CloudSync & Transfer Code)
- Upgraded `SaveManager` (`godot/core/save_manager.gd`) to `SAVE_VERSION = 4` with `sync_meta` (`save_uuid`, `updated_at_unix`, `last_platform`, SHA-256 `checksum`), automatic `v1 -> v2 -> v3 -> v4` migration, `verify_checksum()`, `compare_saves()` conflict/timestamp comparator, and gzip+Base64 `HINEL4:...` Transfer Code encode/decode.
- Created `CloudSyncManager` autoload (`godot/core/cloud_sync.gd`, registered in `project.godot`) with non-blocking `HTTPRequest` Supabase PostgREST adapter reading config from `user://cloud_config.json` or env vars (zero hardcoded keys), offline-first local save + background push on Save Notebook, zone transition, and battle victory.
- Built `SyncTransferModalUI` (`godot/ui/sync_modal.gd`) wired into Title Screen, Pause Menu, and `main.gd` with Copy/Paste Transfer Code, Cloud Check, and side-by-side Cloud Conflict Resolution UI.

## Session Update — 2026-12-29 (Cross-Platform Step 4: Unit Tests & Export Guide)
- Added `test_save_v4_transfer_and_conflict` to `godot/tests/run_tests.gd` covering v3->v4 migration, SHA-256 tamper detection, gzip+Base64 `HINEL4:` Transfer Code round-trip & malformed rejection, and `compare_saves()` timestamp/UUID conflict resolution.
- Authored `docs/09-cross-platform-build.md` covering Windows Desktop (Forward+ Vulkan), Android APK (Mobile Renderer, ARM64, ETC2/ASTC), Supabase `player_saves` Cloud Sync + offline Transfer Code setup, and release verification commands.

## Session Update — 2026-12-29 (v1.30 — World Building & Dynamic Biome Atmosphere Step 1)
- Authored `docs/08-world-map-spec.md` and data-driven 8-zone topology `godot/content/data/zones.json` (with `ContentDB` alias resolution and `ContentValidator` checks for unique zone IDs, portal targets, spawn tags, unlock flags, NPC/enemy refs, and atmosphere `.tres` existence).
- Built Dynamic Biome Atmosphere & Wind Engine: `BiomeAtmosphereProfile` (`res://world/atmosphere/biome_atmosphere_profile.gd`), `BiomeAtmosphereManager` autoload (`res://world/atmosphere/biome_atmosphere_manager.gd`) driving global shader parameters (`global_wind_dir`, `global_wind_strength` with multi-octave gusts, `biome_tint_color`, `biome_wetness`) + themed Transition Curtain + procedural biome ambience crossfade in `AudioManager`, plus all 8 `.tres` profiles in `godot/world/atmosphere/profiles/`.
- Built 5 reusable environment shaders in `godot/assets/shaders/biome/`: `wind_foliage`, `god_ray_shaft`, `energy_crystal_tile`, `neon_wet_surface`, and `painterly_bevel_stone`, plus `BiomeVfx` (`godot/world/props/biome_vfx.gd`) and `ProceduralMaterials` helpers.
- Upgraded `SaveManager` v4 (`current_zone_id`, `spawn_id`, `discovered_zones`, legacy v4 checksum backward-compatibility), `GameState`, and `WorldRoot` (data-driven `zones.json` loader + `spawn_id` + `BiomeAtmosphereManager` hook).
- Built illustrated **World Map & Fast Travel Overlay (`[M]`)** (`godot/ui/world_map_ui.gd` + `godot/assets/ui/world_map_hinel.jpg`) wired into `HudOverlayUI` and `main.gd`.
- Upgraded & polished all 3 Chapter 1 zones: `bengkel_hinel` (sunlit valley window + swaying branches + diagonal golden god-rays + Kaanul crystal pillars + dust/steam/data sparks), `distrik_kuningan` (Steampunk-Neon Metropolis with cyan/magenta/amber vacuum-tube signage, wet puddle street shader, neon dust, night drizzle, steam vents, burnout smoke, and South/North railway gates), and `ruang_mental` (Kaanul energy-tile arena inlay, crystal pillars, violet rift beams, floating void debris MultiMesh, drifting chalk glyphs, counter-flowing violet/teal sparks, and Root Conduit).
- Bumped Godot version to `1.30` and verified all gates green: `check_godot_project.py` (0 err / 0 warn, 206 files), `check_scripts_compile.gd` (76/76), `compile_shaders.gd` (16/16), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (105/105), `integration_runner.tscn` (51/51), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2026-12-29 (v1.30 — World Building Step 2: Zone 4 `pelabuhan_data.tscn`)
- Created animated ocean shader `godot/assets/shaders/biome/coastal_ocean.gdshader` (wind-driven waves, shoreline pier foam, Dual-Tier PC/Mobile rendering, and live reactive `leakage_level` caustics radiating from twin harbor outflow pipes).
- Created compound multi-part prop factory `godot/world/props/harbor_props.gd` (`HarborProps`): Harbor Steam Railway Station, Teal Pump Tower + Twin Giant Outflow Pipes, Rotating Lighthouse (`SpotLight3D` + sweeping volumetric god-ray cone), moored bobbing Ironclad Steamer ("SS Generalizer") with paddlewheel & twin funnels, Brass Cargo Crane, Corrupt vs Clean Data Containers, and interactive 3-Valve Leakage Valve assemblies.
- Built `godot/world/zones/pelabuhan_data.tscn` + `godot/world/zones/pelabuhan_data.gd` (`ZonePelabuhanData`): wet timber pier (`biome_wetness = 0.70`), bevelled mossy stone quay, interactive 3-Valve **Leakage Valves** puzzle (`Target Drain`, `Scaler Bypass`, `Future Lock`) that clears the sea shader & outflow particles in real time and unlocks `+25 Scrap`, `+1 Insight`, `"data-leakage"` Codex, Pier Audit Dais (`story.bab2.complete`), and East Forest Trail archway toward `hutan_keputusan`.
- Added humanized Chapter 2 Codex entries (`data-cleaning`, `data-leakage`) to `codex.json`, dialogues (`pelabuhan-manifest`, `pelabuhan-dock-audit`) to `dialogues.json`, flipped `pelabuhan_data` `implemented: true` in `zones.json`, and added integration coverage in `test_runtime_integration.gd`.
- Verified all gates green: `check_godot_project.py` (0 err / 0 warn, 212 files), `check_scripts_compile.gd` (78/78), `compile_shaders.gd` (17/17), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (105/105), `integration_runner.tscn` (58/58), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2026-12-29 (v1.30 — World Building Step 3: Zone 5 `hutan_keputusan.tscn`)
- Created dappled emerald forest floor shader `godot/assets/shaders/biome/forest_moss_ground.gdshader` (moss turf, flagstone decision trails, sparkling forest brook, and wind-swaying leaf-dappled sunlight pattern).
- Created *Indivisible*-inspired prop & vegetation factory `godot/world/props/forest_props.gd` (`ForestProps`): gnarled root-wrapped mossy stone ruins & bronze-gear canopy trees, Mother Tree Ensemble Shrine (3 orbiting voting crystals + Kaanul dais), Condition Lantern Shrines, Root Node Archways, `MultiMeshInstance3D` meadow (850 wind grass blades + 160 pastel wildflowers), swirling falling leaf particles, and airflow wind ribbons.
- Built `godot/world/zones/hutan_keputusan.tscn` + `godot/world/zones/hutan_keputusan.gd` (`ZoneHutanKeputusan`): 7 prominent diagonal pale emerald-gold volumetric god-rays, rich Dual-Tier leaf/pollen/wind-ribbon/mist particle layers, interactive 3-Node **Binary Split** ML puzzle (*Root Gini*, *Entropy Branch*, *Max-Depth Pruning Lock*) awarding `+30 Scrap`, `+1 Insight`, `"decision-trees"` Codex, and activating the Mother Tree Ensemble Shrine (`random-forest` Codex + `story.bab3.complete`), plus all 4 regional portals.
- Updated `zones.json`, `codex.json`, `dialogues.json`, `run_tests.gd`, `test_runtime_integration.gd`, and `zone_shots.gd`.
- Verified all gates green: `check_godot_project.py` (0 err / 0 warn, 218 files), `check_scripts_compile.gd` (80/80), `compile_shaders.gd` (18/18), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (105/105), `integration_runner.tscn` (65/65), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2026-12-29 (v1.30 — World Building Step 4: Zone 6 `puncak_gradien.tscn`)
- Created terraced alpine loss-landscape shader `godot/assets/shaders/biome/alpine_contour_snow.gdshader` (wind-carved snowdrifts, glowing topographical loss contours highlighting Local Minimum Basin vs Global Minimum Summit, sunset ice sparkle).
- Created compound alpine prop factory `godot/world/props/alpine_props.gd` (`AlpineProps`): snow-capped stone Brass Observatory with revolving slotted copper dome, brass refractor telescope, and wind-reactive anemometer; Contour Arch Bridges; sunken Local Minimum Basin; 3 gimballed Gradient Calibration Gyro-Pylons; colossal mountain backdrop peaks; and diagonal driving snow flurries.
- Built `godot/world/zones/puncak_gradien.tscn` + `godot/world/zones/puncak_gradien.gd` (`ZonePuncakGradien`): golden-peach sunset lighting + 4 low-angle god-rays, strongest alpine wind shear (`wind_strength = 1.50`), Dual-Tier driving snow/drift/wind-ribbon particles, 3-Pylon **Gradient Convergence** puzzle (*Step Size Damper*, *Momentum Flywheel*, *L2 Ridge Stabilizer*) awarding `+35 Scrap`, `+1 Insight`, `"momentum-minima"` Codex, and activating the Observation Summit (`regularization-l2` Codex + `story.bab4.complete`), plus all 4 regional portals.
- Updated `zones.json`, `codex.json`, `dialogues.json`, `run_tests.gd`, `test_runtime_integration.gd`, and `zone_shots.gd`.
- Verified all gates green: `check_godot_project.py` (0 err / 0 warn, 224 files), `check_scripts_compile.gd` (82/82), `compile_shaders.gd` (19/19), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (105/105), `integration_runner.tscn` (72/72), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2026-12-29 (v1.30 — World Building Step 5: Zone 7 `benteng_besi.tscn` + 5 WANTED ML Pioneers)
- Created molten iron grating shader `godot/assets/shaders/biome/forge_grate_floor.gdshader` (flickering furnace magma trenches under forged-iron grates + glowing backward-flowing Backpropagation conduit vein).
- Created industrial prop factory `godot/world/props/forge_props.gd` (`ForgeProps`): Main Gear Gate (twin grinding gears), Blast Furnace Bays, sweeping cold blue-white Patrol Searchlights, Reverse-Order Backpropagation Layer Nodes, Rising Furnace Embers particles, and the procedural **Authority "WANTED: DEAD OR ALIVE" 5-ML-Pioneer Poster Wall** (5 distinct scorched parchment portraits: **Andrew Ng**, **Yann LeCun**, **Geoffrey Hinton**, **Yoshua Bengio**, **Fei-Fei Li**).
- Built `godot/world/zones/benteng_besi.tscn` + `godot/world/zones/benteng_besi.gd` (`ZoneBentengBesi`): Dual-Tier rising embers / falling dark ash / heavy furnace smoke particles, strict reverse-order **Backpropagation** puzzle (`Layer 3 -> Layer 2 -> Layer 1`, rejecting out-of-order attempts) awarding `+40 Scrap`, `+1 Insight`, `"backpropagation"` Codex, Furnace Core Arena (`story.bab5.complete`), Wanted Wall inspection (`benteng-wanted-wall` choice menu unlocking `"systemic-bias"` Codex), and all 3 regional portals.
- Fixed standalone `--script` autoload lookup in `godot/world/flicker_light.gd` (`get_node_or_null("/root/GameState")`) for zero `SCRIPT ERROR` lines across all headless test runners.
- Verified all gates green: `check_godot_project.py` (0 err / 0 warn, 230 files), `check_scripts_compile.gd` (84/84), `compile_shaders.gd` (20/20), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (106/106), `integration_runner.tscn` (79/79), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2026-12-29 (v1.30 — World Building Step 6 COMPLETE: Zone 8 `pusat_frontal.tscn` Finale — All 8/8 Regions Live!)
- Created real-time animated spiral sky shader `godot/assets/shaders/biome/cosmic_vortex_sky.gdshader` (`shader_type sky`) swirling obsidian, violet, and magenta plasma arms over a HINEL-0 teal counter-horizon, automatically mounted by `BiomeAtmosphereManager` for `cosmic_singularity`.
- Created `godot/world/props/singularity_props.gd` (`SingularityProps`): nested rotating Singularity Core gyroscope monument, 3 Grand Synthesis Memory Resonators, segmented Dimensional Lightning Arc bolts (respecting `GameState.reduce_flash`), and 160-shard rotating `OrbitalCrystalShards` `MultiMeshInstance3D`.
- Built `godot/world/zones/pusat_frontal.tscn` + `godot/world/zones/pusat_frontal.gd` (`ZonePusatFrontal`): Memory Fragment Causeway & Final Vortex Arena (`energy_crystal_tile`), Dual-Tier orbital shard dust / magenta void pull / pure teal counter-spark particles, 3-Resonator **Grand Synthesis** check awarding `+50 Scrap`, `+2 Insight`, `"grand-synthesis"` Codex, and harmonizing the Final Vortex Core (`story.finale.complete`), plus return rifts to `puncak_gradien` and `benteng_besi`.
- Flipped `pusat_frontal` `implemented: true` in `zones.json` (all 8/8 World of HINEL regions now 100% live and fast-travelable on `[M]` World Map), updated `docs/08-world-map-spec.md`, `codex.json`, `dialogues.json`, `run_tests.gd`, `test_runtime_integration.gd`, and `zone_shots.gd`.
- Verified all gates green: `check_godot_project.py` (0 err / 0 warn, 236 files), `check_scripts_compile.gd` (86/86), `compile_shaders.gd` (21/21), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (106/106), `integration_runner.tscn` (85/85), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2026-12-29 (v1.31 — Live 3D Miniature World Map Diorama + Developer Password Unlock `turbo123` + Android APK CI)
- Removed AI-illustrated `godot/assets/ui/world_map_hinel.jpg` completely.
- Built `godot/ui/world_map_diorama_3d.gd` (`WorldMapDiorama3D`) rendered live inside `WorldMapUI`'s `SubViewport` (paused to `UPDATE_DISABLED` when closed for zero gameplay overhead), assembled 100% from HINEL's own 3D procedural props & shaders (`coastal_ocean`, `HarborProps`, `ForestProps`, `AlpineProps`, `ForgeProps`, `SingularityProps`, `ProceduralMaterials`) with animated miniature landmarks, glowing conduit/rail/rift connectors, golden current-region beacon, and `Camera3D.unproject_position()` pin tracking across all 8 zones.
- Added Developer Mode unlock (`GameState.unlock_dev_mode("turbo123")` / `lock_dev_mode()`) wired into `WorldMapUI` (touch-friendly password `LineEdit` + Unlock/Lock button) and `InteractableProp` (lets developers fast-travel or walk through all 8/8 region portals directly during testing).
- Configured Android export readiness (`godot/project.godot` ETC2/ASTC + Mobile Vulkan + Sensor Landscape + disabled long-press right-click, `godot/export_presets.cfg` with `include_filter="*.json"`, and `.github/workflows/android-apk.yml` auto-building `HINEL-v1.31-android-debug.apk`).
- Verified all gates green: `check_godot_project.py` (0 err / 0 warn, 237 files), `check_scripts_compile.gd` (87/87), `compile_shaders.gd` (21/21), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (108/108), `integration_runner.tscn` (91/91), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2026-12-31 (v1.31 — Standalone Windows `.exe` Export & Repo Documentation Tidying)
- Downloaded official Godot 4.8-stable Windows x86_64 export templates (CRC32-verified) into `%APPDATA%\Godot\export_templates\4.8.stable\`.
- Exported single self-contained executable `build/windows/HINEL-v1.31.exe` (`113.2 MB`, `embed_pck=true`, all 9 `content/data/*.json` files verified packed, 0 savepack errors/warnings, headless smoke test exit 0).
- Removed stray untracked duplicate folder `docs/.commandcode/`.
- Added `docs/README.md` index (active `v1.31` specs vs design refs vs raw art + AI brainstorming file guide).
- Updated `README.md` (fixed stale test counts `108`/`91`, `SaveManager v1->v4`, `8 zones`, Windows `.exe` launch instructions, and Quick Folder Guide table) and `scripts/play-godot.ps1` (`v1.31` banner).
- Kept `godot/`, `src/`, `public/`, `package.json`, etc. at root so Godot `res://`, legacy web npm scripts, and GitHub Actions CI stay 100% intact.
- Grouped `docs/` into themed subfolders (`01-desain/`, `02-cerita/`, `03-combat/`, `04-roadmap-mobile-pc/`) preserving `docs/8bits visual/` untouched, and updated live links in `README.md`, `docs/README.md`, and docs cross-references.
- Added `scripts/sync-ai-context.ps1` generating gitignored drag-and-drop snapshot packs under `ai-context/` (`01-wajib/`, `02-desain/`, `03-cerita/`, `04-combat/`, `05-roadmap-mobile-pc/`) so AI brainstorming packs include live JSON/config copies without moving any Godot runtime files.

## Session Update — 2026-12-31 (Story Phase 1 + Phase 2: Bab 2 *Salt & Noise*, Transitional Sub-Map `jalur_kabut_akar`, Bab 3 *Canopies of Doubt* & Deep Crew Psychology)
- **Phase 1 (completed earlier via `/teamwork`, verified):** 8-zone curriculum alignment, `CortexLink` party banter (`banter.json` + `banter_overlay.gd`), `distrik-authority-crate` near Marta's stall, Pioneer Note #1 (`[VISION ARCHIVE]`, Fei-Fei Li withheld), `npc-nora-tides` (`RigNoraTides`), 2-phase `nf-sludge-mire` (`impute_guard()`) & `nf-leakage-illusionist` (`fit_train_only()`, `tech-clean-manifest`, HINEL-0 Teal Filter Ring).
- **Phase 2 (implemented directly after `/grill-me`, zero `/teamwork`):**
  - Added transitional biome-blending sub-map `godot/world/zones/jalur_kabut_akar.{gd,tscn}` + `jalur_kabut_akar.tres` (`salt_to_canopy`), connecting `pelabuhan_data` (wet timber pier, sea mist, teal pipes) <-> `hutan_keputusan` (mossy stone, clockwork trees, wildflowers, emerald leaves, god-rays) with roaming anomalies (`nf-salt-briar` + `scrap-hound`), border marker dialogue (`jalur-border-marker`), and Nora/Bob backstory banter.
  - Turned `[M]` World Map (`WorldMapUI` + `WorldMapDiorama3D`, now 9 pins) into a **read-only navigation map** for normal players (travel via roads/sub-maps), while keeping `turbo123` Developer Mode instant jump working.
  - Built articulated 3D rig `godot/actors/rigs/rig_tala_bough.gd` (`npc-tala-bough`), 3D visuals for `nf-salt-briar`, `nf-briar-judge`, and `nf-splintered-self` in `enemy_actor_3d.gd`, and baked all **13** animated 3D expression portrait sheets on RTX 5060 (fixing `SporeLanternStaff` hide timing on Tala and framing on Briar-Judge & Splintered-Self).
  - Implemented `syntax-prune-depth` (`prune_depth()`) & `syntax-ensemble-vote` (`ensemble_vote(3)`), `tech-f1-balance`, Phase II mechanics in `arena_controller.gd`, and **HINEL-0's 3 orbiting Mini Voting Crystals** shoulder upgrade in `rig_hinel_0.gd` / `companion_hinel0.gd`.
  - Authored full English Chapter 3 + deep crew psychology dialogues in `dialogues.json` & `banter.json`: mandatory canon hubris beat (`hutan-hubris-mistake` + HINEL-0's first independent rebuke), Tala's vanished mother/rule-overfitting grief, Nora's shipwreck guilt, Marta's confession behind her Authority crates, Pioneer Note #2 (`[CONVOLUTION FORGE]`, Yann LeCun withheld), and **Bob's Memory Altar** (`mental-bob-memory` in `ruang_mental.gd`, unlocking `+2 Insight` & Codex `decision-ensemble-memory`).
  - Refactored `CurriculumSystem.get_current_slot()` (`curriculum.gd`) to resolve by `zoneId` instead of hardcoded numeric indices so transitional sub-maps never shift chapter slots.
- **Verification (all green):** `check_godot_project.py` (0 err / 0 warn, 255 files), `check_scripts_compile.gd` (92/92), `compile_shaders.gd` (21/21), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (392/392), `integration_runner.tscn` (159/159), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2026-12-31 (Story Phase 3: Bab 4 *Wind Over the Basin* + Bab 5 *The Furnace Ledger* + 2 Three-Tier Sub-Maps + Core Crew #7 Warden Kaelen + 5 ML Pioneers Reveal)
- Added 2 **3-tier transitional sub-maps** (`zones.json`, `curriculum.json`, `WorldMapDiorama3D` now 11 pins):
  - `godot/world/zones/jalur_lereng_angin.{gd,tscn}` + `jalur_lereng_angin.tres` (`emerald_to_alpine`: Greenery → Rocky Mist Climb → Snow Ridge, roaming `nf-gust-ram`).
  - `godot/world/zones/jalur_abu_besi.{gd,tscn}` + `jalur_abu_besi.tres` (`alpine_to_forge`: Snow → Soot & Pipes → Molten Gate, roaming `nf-cinder-sentinel`).
- Implemented Core Crew #7 **Warden Kaelen (`npc-kaelen-warden`)** redemption arc (`godot/actors/rigs/rig_kaelen_warden.gd` wired via `npc_billboard.gd`), Bob confrontation & reconciliation, and `kaelen-redemption` Codex.
- Implemented 4 new 2-phase ML bosses (`nf-overshoot-stag`, `nf-vanishing-wraith`, `nf-false-positive-phantom`, `nf-furnace-warden`) + 2 transition mobs in `enemy_actor_3d.gd` & `arena_controller.gd`, 4 new syntaxes (`momentum_step()`, `l2_anchor()`, `subgroup_audit()`, `backprop_chain()`) in `syntax_actions.gd`, 2 passive techniques (`tech-steady-descent`, `tech-fairness-lens`), and **2 HINEL-0 visual upgrades** (**Brass Momentum Gyro-Ring** & **Golden Backprop Spine Halo**).
- Planted Pioneer Notes #3 (`[DESCENT LEDGER]`), #4 (`[BACKPROP CHRONICLE]`), #5 (`[ATTENTIVE CONSCIENCE]`) withholding scientist names until the full **Chapter 5 WANTED Wall Reveal** (`benteng-wanted-wall`, `pioneers-ledger` Codex) defining all 5 ML Pioneer classes & stamps: Fei-Fei Li (*Archivist of Sight*), Yann LeCun (*Forgemaster of Layers*), Andrew Ng (*Surveyor of Slopes*), Geoffrey Hinton (*Whisperer of Backflow*), Yoshua Bengio (*Seer of Context & Justice*).
- Baked all **18** animated 3D expression portrait sheets on RTX 5060.
- **Verification (all green):** `check_godot_project.py` (0 err / 0 warn, 270 files), `check_scripts_compile.gd` (95/95), `compile_shaders.gd` (21/21), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (443/443), `integration_runner.tscn` (164/164), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.


## Session Update — 2026-12-31 (Story Phase 4 Finale: *The Question*, `jalur_celah_frontal`, 4-Phase `mc-negafront` & All 7 Core Crew Arcs Complete)
- Added 3-tier transitional sub-map `godot/world/zones/jalur_celah_frontal.{gd,tscn}` + `jalur_celah_frontal.tres` (`twilight_to_singularity`: Frost & Iron convergence -> Quiet Camp brass lantern with 7 seats -> Obsidian Singularity Rim, roaming `nf-memory-echo`), spliced cleanly between `puncak_gradien` / `benteng_besi` and `pusat_frontal` (`zones.json`, `curriculum.json`, `WorldMapDiorama3D` now **12 pins**).
- Implemented colossal 4-phase finale boss `mc-negafront` (*The Great Frontal*: Phase I *Memorized Weight* 100%, Phase II *Chasing Perfection* 75%, Phase III *Silent Collapse* 50%, Phase IV *The Question* 25% — resolved peacefully via Shield + Slow-Mo, `early_stop()`, or `generalize_grace()` setting `story.finale.path = "grace"`, or enduring through with `"endure"`).
- Added `syntax-generalize-grace` (`generalize_grace()` in `syntax.json` / `syntax_actions.gd`), `tech-open-question` (`techniques.json`), and `nf-memory-echo` (`enemies.json`).
- Built articulated dark-mirrored Hinel 3D visual `build_mc_negafront_visual()` (tapered high-collared coat lapels, swept hair spikes, snug brass forehead goggles with magenta/teal lenses, asymmetric crystalline wings, orbiting ledger halo rings) + `build_memory_echo_visual()` in `enemy_actor_3d.gd`, and baked all **19/19** animated 3D expression portrait sheets on RTX 5060 (visually verified upgraded `mc-negafront_sheet.png`).
- Authored humanized, em-dash-free Phase 4 dialogues (`59` total), banters (`17` total), and Codex entries (`21` total):
  - `jalur-celah-camp`: heartfelt pre-finale camp scene giving every member of the 7 Core Crew a concrete personal arc (Marta's cracked teacup for Tomas, Nora reading the 7 missing sailors' names aloud, Tala passing her mother's brass gear hairpin to HINEL-0, Bob laying down his broken badge and calling Hinel by his first name, Kaelen laying down his warden signet, Hinel admitting his fear of being ordinary, HINEL-0 asking who repairs Hinel when the lamp runs dry).
  - 3 Resonator duet scenes (`pusat-resonator-data`, `pusat-resonator-model`, `pusat-resonator-ethics`), `pusat-negafront-intro`, `pusat-negafront-defeat` (**2 ending branches**: `open-workshop` vs `quiet-watch`), `pusat-final-vortex`, and `pusat-epilogue-return` (reachable at Bengkel HINEL's chalkboard post-finale).
  - Codex entries: `acceptance-over-burnout`, `the-seven-voices`.
- **Verification (all green):** `check_godot_project.py` (0 err / 0 warn, 275 files), `check_scripts_compile.gd` (96/96), `compile_shaders.gd` (21/21), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (487/487), `integration_runner.tscn` (167/167), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.


## Session Update — 2026-12-31 (Full ML Evolution + Constellation Skill Tree `[T]` & Evolution HUD Complete)
- **Full Basic -> Advanced ML Curriculum (`codex.json` 34 entries, `curriculum.json` 12 slots):**
  - Added 13 humanized Codex entries closing every pedagogic gap across Chapters 1–5: `train-val-test-split`, `loss-functions` (MSE / Log-Loss), `categorical-encoding`, `class-imbalance`, `roc-auc-threshold`, `kfold-cv`, `gradient-boosting`, `hyperparameter-tuning`, `pca-dim-reduction`, `adam-optimizer`, `activations-relu`, `dropout-normalization`, and `attention-intro` (tied to Yoshua Bengio `[ATTENTIVE CONSCIENCE]`).
- **Real Cortex ML Evolution (`godot/systems/cortex/`):**
  - Built 3 real deterministic pure-GDScript classifiers inheriting `CortexClassifier`:
    - `DecisionTreeClassifier` (`decision_tree_classifier.gd` — CART Gini splits + regularization-driven `max_depth` pruning).
    - `RandomForestClassifier` (`random_forest_classifier.gd` — 5 bootstrapped trees with feature/threshold diversity & majority-vote probabilities).
    - `MiniMlpClassifier` (`mini_mlp_classifier.gd` — 2-layer `2 -> 8 -> 1` LeakyReLU/Sigmoid neural net with real backpropagation, L2 weight decay, and selectable `sgd` / `momentum` / `adam` optimizers).
  - Upgraded `LogisticClassifier` (`sgd` / `momentum` / `adam`), `CortexDataset` (5 chapter patterns: `binary`, `noisy_harbor`, `xor_canopy`, `curved_basin`, `skewed_forge` + sealed 20-point `test` holdout while keeping `generate_binary()` 70/30 backward-compatible), `CortexMetrics` (`log_loss`, `roc_auc`, `test_accuracy`), and `CortexTrainer` (`get_recommended_model()`).
- **Constellation Skill Tree `[T]` & Evolution HUD (AC Valhalla / Elden Ring style):**
  - Created data-driven 23-star constellation graph `godot/content/data/skill_tree.json` (4 branches: Data & Metrics, Classical & Trees, Optimization, Deep & Fairness) validated by `ContentValidator` and loaded in `ContentDB`.
  - Built `SkillTreeSystem` (`godot/systems/progression/skill_tree.gd`) with hybrid Story/Boss + Insight/Scrap unlocks, legacy `TechniqueTree` sync, 6 Evolution Tiers (`Mk.I Prototype` -> `Mk.VI Audited Core`), passive `validation_bonus` / `power_bonus` wired into `CombatMath` & `ArenaController`, and full progress counters (Chapters, Bosses, Codex, Pioneers, Crew, Stars, available Insight stars).
  - Built `SkillTreeUI` (`godot/ui/skill_tree_ui.gd`) with custom `_draw()` starfield constellation graph, glowing branch links, pulsing unlockable stars, and touch-friendly inspector; bound `open_skill_tree` (`[T]`) in `project.godot` and wired into `main.gd`.
  - Upgraded `CortexWorkbenchUI` (multi-model cycling across all unlocked models, optimizer toggle, Dataset Pattern & Model Fit Recommendation banner, extended metrics), `ScatterPlotView` (sealed Test triangles), and `HudOverlayUI` (top-bar `Tree [T]` button with `*` ready indicator + bottom-left `Mk.X · Stars X/23 · Ch X/5` live badge, mobile-safe!).
  - Preserved 100% Save v4 backward compatibility (optional `robot.unlocked_skills` safely defaults for legacy saves).
- **Verification (all green):** `check_godot_project.py` (0 err / 0 warn, 285 files), `check_scripts_compile.gd` (101/101), `compile_shaders.gd` (21/21), `check_3d_scene.gd` (0 issues), `content_validator.gd` valid, `run_tests.gd` (519/519), `integration_runner.tscn` (170/170), legacy web `npm test` (19/19), `npm run build`, `npm run validate-content`.

## Session Update — 2027-01-01 (Painted world look + 16 sub-maps)
- Original hand-painted look (no third-party art): `world/props/painterly_scenery.gd` + `assets/shaders/painted/*` (painted sky, parallax vista cards, water / cloud sea, foliage, flagstones). Themes are chosen per zone through the new `scenery` field in `zones.json`; outdoor zones use a lower camera offset so the horizon is visible, and tall north walls were lowered to ledges with invisible guards.
- 16 data-driven sub-maps (2 per main region) built by `world/zones/sub_area.gd`; each has a gate in its parent, a return gate and one lore dialogue. Entries carry `parent_zone`, are exempt from curriculum coverage, and show in the World Map inspector (12 main pins unchanged, small orbs on the diorama).
- No battles, curriculum slots or save-format changes added. Version strings left untouched.
- Verification: `check_godot_project.py` 0/0, `check_scripts_compile.gd` 104/104, `compile_shaders.gd` 26/26, `content_validator.gd` valid, `run_tests.gd` 592/592, `integration_runner.tscn` 269/269. Screenshots rendered on software Vulkan; not tested on a real GPU or phone. Legacy web: `npm test` 19/19, `npm run build`, `npm run validate-content` passed. `check_3d_scene.gd` not run.

## Session Update — 2027-01-01 (20 low-poly 3D characters + 12 new residents)
- New skinned models for Hinel, HINEL-0, 6 existing speakers and 12 new residents: `tools/characters3d/` (procedural Blender build, A-pose, one 512px PBR atlas each, face blendshapes, elbow/knee correctives). 5,772 to 9,328 triangles per character, average 7,566.
- Runtime: `actors/rigs/rig_model.gd` (+ `rig_model_hinel0.gd`) drives the skeleton from the existing pivot animation, with `TwoBoneIK3D` for planted feet while idle, `SpringBoneSimulator3D` for hair / coat tails / scarves, and `char_pbr` / `char_hair` / `char_outline` shaders.
- 12 new NPCs placed in sub-maps with one dialogue graph each. Four sub-maps still have no resident: `mental_jembatan_pikiran`, `puncak_air_terjun`, `benteng_halaman_roda`, `pusat_pecahan_memori`.
- Portrait sheets for the 20 characters re-baked from the new models. Negative Frontal bosses unchanged. The old procedural rig scripts remain in the repo but the player, companion and NPCs no longer use them.
- Limits: single atlas (Godot has no UDIM), procedural folds (no hand sculpt), skin uses backlight (screen-space SSS stalled with the outline pass on the software renderer), LODs are Godot auto-generated.
- Verification: `check_godot_project.py` 0/0, `check_scripts_compile.gd` 105/105, `compile_shaders.gd` 29/29, `run_tests.gd` 797/797, `integration_runner.tscn` 305/305, legacy web `npm test` 19/19, `npm run build`, `npm run validate-content`. Screenshots rendered on software Vulkan only; no real GPU or phone test, so frame rate is not measured.

## Session Update — 2027-01-01 (8-Bit Fonts, CRT ML Workbench HUD, 24 FPS Stepped ML Combat & Android Touch HUD)
- **8-Bit Open-License Typography (`godot/assets/fonts/`):** Bundled SIL OFL `PixelifySans.ttf`, `PressStart2P-Regular.ttf`, and `VT323-Regular.ttf`, set global `gui/theme/custom_font` in `project.godot`, and upgraded `SteampunkTheme` (`theme_builder.gd`) with custom pixel buttons, crisp `HSlider` grabbers, and font fallback chains.
- **Retro CRT ML Workbench (`cortex_workbench.gd`, `scatter_plot_view.gd`):** Rebuilt Workbench into a riveted steampunk diagnostic deck with live `CortexStatusLed`, 6 vacuum-tube Compute pips, 4 KPI cards (`TRAIN`/`VAL`/`TEST`/`GAP`), visual Generalization Bar (`70% MARK`), secondary telemetry strip (`EPOCHS`/`LOG-LOSS`/`ROC-AUC`/`P/R/F1`), and a CRT oscilloscope with 28×28 decision boundary + `p=0.5` contour band, scanlines, corner reticles, and `C1`/`C2`/`C3` K-Means badges.
- **24 FPS Mixed-Cadence Animation & ML Action-RPG Combat:**
  - Upgraded `CharacterVisual3D`, `RigModel`, `VisualRigSlot`, `PlayerHinel`, `CompanionHinel0`, `Hd2dCameraRig` (`trigger_whip_pan`), `AudioManager` (+9 combat SFX), and `char_pbr.gdshader` (PC Ben-Day halftone accent) with locked 24 FPS mixed cadence (`24/12/8/6 FPS`), stepped blocking combat actions, upper/lower masking, Quaternion SLERP turning, look-at target tracking, overfit tremor, and expressive face acting (eye saccades, tension blink, brow-cheek coupling, stepped lip-sync).
  - Created `MlCombatSkills` (`systems/combat/ml_skills.gd`), `CombatVfx3D` (`combat/combat_vfx_3d.gd`), `CombatScreenFxUI` (`ui/combat_screen_fx.gd` + `combat_chromatic_hit.gdshader`), and `CombatActionDeckUI` (`ui/combat_action_deck.gd`), overhauling `ArenaController` with 3-hit combo (`Prototype Strike` -> `Train/Val Partition` -> `Gradient Bolt`), 12 active ML skills across 3 pages (`[1]-[4]`, `[Q]`), Threshold Shift (`[R]` + `F1 Overdrive`), Early Stop precision parry reflection + Impact Frames + Hitstop + Chromatic Aberration hits, and Momentum Step dash chaining.
- **Android Playable Touch HUD (`touch_controls.gd`, `main.gd`):** Built dynamic floating 8-bit Steampunk Compass Virtual Joystick (multi-touch index tracked) + radial right-thumb combat arc (`STRIKE [1/3..3/3]`, `DASH M1-M3`, `PARRY/SHIELD`, `0.1x ML`, 4 circular ML Skill Orbs with clean short labels & live cooldowns, `PG 1/3`, `F1/PREC/RECALL`, compact Combo/Cadence pill, and safe-area notch insets) while auto-hiding the PC keyboard deck on mobile.
- **Verification:** `check_godot_project.py` 0/0 (428 files), `check_scripts_compile.gd` 109/109, `compile_shaders.gd` 30/30, `check_3d_scene.gd` 0 issues, `content_validator.gd` valid, `run_tests.gd` 809/809, `integration_runner.tscn` 306/306.


## Session Update — 2027-01-02 (Particle Reduction, Map Barriers, Bug Fixes & App Icons)
- **Ambient Particle Reduction (~80–85% cut across 12 zones + 4 prop helpers):** Trimmed oversized ambient `GPUParticles3D` counts (e.g., `hutan_keputusan` 1500→220 leaves, `puncak_gradien` 1400→220 snow, `benteng_besi` 1000→160 embers, `distrik_kuningan` 800→140 drizzle) while keeping combat VFX and HINEL-0 shoulder steam intact.
- **Map Perimeter Barriers & Fall-Protection Safety Net:**
  - Sealed missing void barriers in `ruang_mental.gd` (`GuardE_North`, `GuardE_South`, dynamic `_shifter_gate_blocker`, bridge side rails, and 4-sided `ShifterDais` guards + Jolt `collision_layer` toggle), `pusat_frontal.gd` (`CausewayGuardN/S`, `ArenaStepW_N/S`), `distrik_kuningan.gd` (continuous `NorthBoundary`), `jalur_lereng_angin.gd` / `jalur_abu_besi.gd` / `jalur_celah_frontal.gd` (inset guards inside staggered tiers), and `sub_area.gd` (overlapping corner rim bounds).
  - Fixed `arena_controller.gd` Tier 2/3 battle start Y elevation (was hardcoding `y=0.0`, dropping players beneath elevated transitional tiers) and disconnected all 7 player signals in `_cleanup_arena()`.
  - Added automatic out-of-bounds fall recovery (`y < -4.0` → restore `_last_safe_pos`) in `player_hinel.gd` + `world_root.gd`.
- **Technical Bug Fixes & Cleanup:**
  - Disabled physics interpolation on `Hd2dCameraRig` & `Camera3D` to eliminate out-of-physics `Camera3D` runtime warnings.
  - Moved `attack` / `skill_1..4` / `skill_cycle` / `threshold_shift` / `interact` in `player_hinel.gd` to `_unhandled_input()` (and updated `touch_controls.gd` Strike button to `Input.parse_input_event`) so LMB UI clicks no longer bleed into combat attacks.
  - Made `CortexWorkbenchUI` responsive + scrollable (`ScrollContainer` + safe-area viewport clamping) for small/mobile screens.
  - Baked dedicated `negafront-salt-briar_sheet.png` (`1536x1536`) via `bake_3d_portraits.gd` and linked it in `characters.json`.
  - Generated steampunk HINEL app icons (`godot/assets/icons/hinel_icon*.png` + `.ico`) wired into `project.godot` and `export_presets.cfg`.
  - Removed 7 unused legacy procedural rig scripts (+ `.uid` files) from `godot/actors/rigs/` (`toon_char_materials.gd` preserved for boss visuals) and replaced hardcoded `"../../../"` fallback IK path in `rig_model.gd` with dynamic parent traversal.
