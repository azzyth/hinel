# Task Plan: HINEL v1.10 — Godot 4 HD-2D 3D Overhaul

> Plan ID: `2026-12-29-hinel-godot-3d`
> Active pointer: `.planning/.active_plan`
> Legacy web reference plan: `.planning/2026-10-21-hinel-framework/` (v0.10, kept intact)
> Version scheme: `0.10` baseline → **Major `+1.00` (`1.10`)** · **Minor/bugfix `+0.10` (`0.20`)** · **Small fix `+0.01` (`0.11`)**

## Goal
Rebuild HINEL in **Godot 4.8 Standard (GDScript)** inside `godot/` (Major Update **v1.10**) as an **HD-2D / 2.5D linear semi-open world RPG** combining **real-time 3D action + tactical slow-mo ML combat**, **three-layer ML learning**, and **full English VN-grade storytelling** covering the complete Chapter 1 ("Beep Bop") vertical slice.

## Next Step
All `v1.31` features (8/8 zones, live 3D miniature map, `turbo123` dev unlock, Android APK CI run `52546185257`, and local standalone `build/windows/HINEL-v1.31.exe`) are complete and verified. Docs & folder map tidied. Ready for next brainstorming/polish pass (physical Android testing `v1.32`, Forward+ zone screenshots, Chapter 2–5 custom bosses, or Blender `.glb` swaps).

## Current Phase
v1.31 Complete — Live 3D Map, Android CI, Windows `.exe`, and Documentation Cleanup

## Phases

### Phase 0: Tooling, Godot 4.8 Setup & Skills Alignment
- [x] Install 14 base gamedev skills + 13 Godot 4 / 3D skills into `.agents/skills/`
- [x] Install Godot 4.8 Standard via `winget` (`4.8.stable.official.6b1d9928d`)
- [x] Sync 8-bit portraits, sprites, and character sheets into `godot/assets/` via `scripts/sync-godot-assets.ps1`
- [x] Scaffold `godot/project.godot` (v1.10, InputMap, viewport stretch, Jolt Physics, autoloads)
- [x] Update `.planning/` and `AGENTS.md` with v1.10 plan and versioning rules
- **Status:** complete

### Phase 1: Pure Core, Cortex ML Engine & English Content Pipeline
- [x] `godot/core/`: `rng.gd`, `condition_eval.gd`, `save_manager.gd` (JSON v3 + migration v1→v2→v3, `GAME_VERSION="1.10"`)
- [x] `godot/systems/cortex/`: `dataset.gd`, `classifier.gd`, `prototype_classifier.gd`, `logistic_classifier.gd`, `kmeans_clusterer.gd`, `metrics.gd`, `cortex_state.gd`, `trainer.gd`
- [x] `godot/systems/combat/` & `godot/systems/progression/`: `combat_math.gd`, `syntax_actions.gd`, `reward_resolver.gd`, `leveling.gd`, `shop_system.gd`, `technique_tree.gd`, `curriculum.gd`
- [x] `godot/content/`: full English Chapter 1 data (`characters`, `dialogues`, `enemies`, `techniques`, `syntax`, `items`, `codex`, `curriculum`) + `content_db.gd` + `content_validator.gd`
- [x] `godot/tests/run_tests.gd`: 42/42 headless unit tests passing
- **Status:** complete

### Phase 2: HD-2D 3D Exploration Slice (3 Interconnected Zones)
- [x] `godot/autoload/`: `game_state.gd`, `dialogue_runner.gd`, `time_controller.gd`, `audio_manager.gd`
- [x] `godot/assets/shaders/`: `negafront_aura.gdshader`, `hologram_grid.gdshader`
- [x] `godot/actors/`: `sprite_billboard_3d.gd`, `interactable_prop.gd`, `player_hinel.gd`, `companion_hinel0.gd`, `npc_billboard.gd`
- [x] `godot/world/`: `hd2d_camera_rig.gd`, `world_root.gd`, `bengkel_hinel.gd`, `distrik_kuningan.gd`, `ruang_mental.gd`
- **Status:** complete

### Phase 3: VN-Grade Reading UX, ML Workbench Sandbox & Codex
- [x] `godot/ui/theme_builder.gd` + `scatter_plot_view.gd` (real-time decision boundary heatmap + K-Means plot)
- [x] `godot/ui/cortex_workbench.gd` (sandbox + Slow-Mo ML deck: LR/Reg sliders, model switch, Train, Analyze, active syntax, supplies)
- [x] `godot/ui/dialogue_box.gd` (portraits, typewriter + instant-reveal, choices, scrollable Backlog)
- [x] `godot/ui/codex_notebook.gd` (*Hinel's Notebook*), `shop_menu.gd` (Marta's Scrap Shop + Insight Research Tree), `gallery_screen.gd`, `title_screen.gd`, `hud_overlay.gd`
- **Status:** complete

### Phase 4: Real-Time 3D Action + Tactical Slow-Mo ML Combat
- [x] `godot/combat/`: `data_shard.gd`, `attack_telegraph.gd` (amber Seen vs. teal Unseen), `ml_hologram_3d.gd`, `arena_controller.gd`
- [x] `godot/actors/enemies/enemy_actor_3d.gd` (`scrap-hound`, `nf-syntax`, `nf-shifter` 2 phases)
- [x] `godot/main.gd` & `godot/main.tscn` wiring full game flow
- **Status:** complete

### Phase 5: Game Feel, Adaptive Audio & Verification Gates
- [x] Real-time hit-stop + Slow-Mo (`TimeController`), trauma camera shake (`Hd2dCameraRig`), procedural SFX + Slow-Mo low-pass bus (`AudioManager`), accessibility toggles
- [x] Full verification green: `check_godot_project.py` (0 errors/0 warnings), `check_scripts_compile.gd` (53/53), `compile_shaders.gd` (2/2), `check_3d_scene.gd` (0 issues), `content_validator.gd` (pass), `run_tests.gd` (42/42), `integration_runner.tscn` (29/29), 120-frame smoke run (0 errors), legacy web (`npm test` 19/19, `npm run build`, `npm run validate-content`)
- [x] Convenience scripts: `scripts/play-godot.ps1`, `scripts/run-godot-tests.ps1`, `scripts/sync-godot-assets.ps1`
- **Status:** complete
