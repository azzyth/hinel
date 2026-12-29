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
