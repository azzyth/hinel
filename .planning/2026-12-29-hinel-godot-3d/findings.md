# Findings & Architecture Notes — HINEL v1.10 (Godot 4.8 HD-2D Overhaul)

## Version Convention (Owner-Defined)
- Legacy web prototype baseline: **`0.10`**
- Major update (`+1.00`): **`1.10`** (this Godot 4 3D HD-2D overhaul)
- Minor update / bug fixes (`+0.10`): e.g. `0.20`, `1.20`
- Small fixes (`+0.01`): e.g. `0.11`, `1.11`

## Locked Design Decisions (2026-12-29 `/grill-me`)
1. **3D Linear Semi-Open World** — Chapter 1 (*Beep Bop*) spans 3 interconnected 3D zones:
   - *Bengkel HINEL* (workshop + ML Workbench sandbox + curriculum board + save notebook + HINEL-0 bay)
   - *Distrik Kuningan* (free-roam steampunk street/plaza + Bob the Slayer + working Scrap Shop + burnt-out citizens with faint violet Negative Frontal shadows + lore notes + cellar stairs)
   - *Ruang Mental* (surreal purple void floating platforms + Scrap Hound patrols + Syntax arena + flag-gated bridge to Shifter arena)
2. **HD-2D / 2.5D Visual Style** — Real 3D environments, lighting, shadows, and fog with existing 8-bit 4-direction sprite sheets (`400x540`, `100x135` cells) rendered as crisp nearest-neighbor `Sprite3D` billboards. Stylized procedural 3D meshes + shaders for Negative Frontal entities (`Scrap Hound`, `Syntax`, `Shifter`) until/unless 8-bit enemy sheets are added.
3. **Engine & Layout** — **Godot 4.8 Standard (GDScript)** located in `godot/` (`godot/project.godot`). Keeps `res://` isolated from `node_modules/`.
4. **Combat + ML Loop** — Real-time 3D action piloting **Hinel Danka** (WASD + Dash + collect Data Shards) while **HINEL-0** attacks/shields beside him (accuracy scaled live by Seen/Train vs. Unseen/Validation accuracy). Hold/toggle **Tactical Slow-Mo** (`Engine.time_scale = 0.1`) to open the live Cortex Workbench (decision boundary/clusters plot, LR/Regularization sliders, model selector, Train, Analyze, Active Syntax).
5. **Three-Layer ML Learning Loop** — (1) Bengkel ML Workbench Sandbox; (2) Boss-embodied ML flaws + HINEL-0 diagnostic callouts; (3) Optional *Hinel's Notebook* (ML Codex).
6. **Full English Narrative & VN-Grade Reading UX** — All Chapter 1 canon translated/ported cleanly to English with speaker portraits, instant-reveal, scrollable Dialogue Backlog, and Codex.

## Installed Agent Skills (`.agents/skills/`)
27 curated skills from `gamedev-skills/awesome-gamedev-agent-skills`:
- Base/Workflow/Genres/Disciplines (14): `router`, `game-loop`, `game-docs`, `web-game-playtest`, `rpg`, `visual-novel`, `level-design`, `dialogue-systems`, `game-ui-ux`, `game-feel`, `save-systems`, `input-systems`, `create-game-assets`, `audio-design`
- Godot 4 & 3D (13): `godot-3d-essentials`, `godot-gdscript`, `godot-nodes-scenes`, `godot-physics`, `godot-ui-control`, `godot-animation`, `godot-audio`, `godot-resources`, `godot-shaders`, `godot-gdscript-headless-testing`, `camera-systems`, `game-visuals`, `game-ai`

## Godot 4.8 Gotchas Verified via Skills
- Use `maxi`, `maxf`, `mini`, `minf`, `clampf`, `clampi`, `absf` (not Variant-returning `max`/`min`/`clamp`/`abs`) to avoid `inference_on_variant` parse errors.
- Always run `godot --headless --path godot --import` before headless script/test runs so `.godot/` class cache exists.
- Godot exits `0` even on `SCRIPT ERROR`; headless test runner must explicitly count failures and call `quit(1 if failed > 0 else 0)`, and smoke runs must scan logs for `SCRIPT ERROR` / `ERROR:`.
- `Node3D` in 4.8 uses `NOTIFICATION_ENTER_WORLD` / `NOTIFICATION_EXIT_WORLD` instead of `_enter_world`.
- Every 3D scene needs its own `DirectionalLight3D` + `WorldEnvironment` + one `current = true` `Camera3D`.
- Set `mouse_filter = Control.MOUSE_FILTER_IGNORE` on decorative overlays/HUD containers so clicks pass through.
