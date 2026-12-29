# HINEL (`v1.20`)

![Version](https://img.shields.io/badge/Version-v1.20-brightgreen)
[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
![GDScript](https://img.shields.io/badge/GDScript-2.0-355570)
![Forward+](https://img.shields.io/badge/Renderer-Forward%2B%203D-C9A227)
[![Legacy Web](https://img.shields.io/badge/Legacy%20Web-v0.10%20React%20%2F%20TS-3178C6?logo=typescript&logoColor=white)](#legacy-web-prototype-v010)

**H**ighly **I**ntegrated **N**eural **E**xplicit **L**ife is a steampunk 3D action RPG built in Godot 4.8 about teaching an automaton to learn from noisy data. You play as **Hinel Danka**, a young mechanic in the Brass District, training his brass automaton **HINEL-0** to generalize to unseen patterns while confronting **Negative Frontals**, entities born from human burnout and blind optimization.

Current version: `v1.20` (Godot 4.8 3D Overhaul). The original browser prototype (`v0.10` in React + TypeScript) is preserved alongside it in `src/` as a reference.

## What's inside right now

- **Three Interconnected 3D Zones (Chapter 1: Beep Bop):** Explore *Bengkel HINEL* (your workshop and ML workbench), *Distrik Kuningan* (dusk cobblestone square, Bob the Slayer, Marta's Brass Stall, and the Exhausted Draftsman), and *Ruang Mental* (an inverted void arena housing Scrap Hound, Syntax, and Shifter).
- **Stylized 3D Cel-Shaded Characters & Animated 3D Portraits:** Articulated 3D character rigs with 3-step cel shading, inverted-hull ink outlines, stepped 10 FPS boss motion, and `.glb` auto-swap support (`godot/assets/models/<name>.glb`). Dialogue boxes, the Title Screen, and the Character Gallery use 3D-baked animated expression sprite sheets (6 expressions: `neutral`, `smile`, `sad`, `worried`, `determined`, `surprised`, with idle blinking and talking frames).
- **Real-Time Combat + Tactical Slow-Mo ML Workbench (`0.1x`):** Move and dodge telegraphed waves in real time as Hinel while commanding HINEL-0 to strike or shield. Drop into `0.1x` Tactical Slow-Mo at any moment to inspect live decision boundaries or K-Means clusters, tune Learning Rate and Regularization, switch between Prototype and Logistic Regression, and cast unlocked syntax (`split_bersih()`, `early_stop()`, `keys_of_regression()`). Amber waves test seen training data; teal waves test unseen validation data.
- **Diegetic Proximity Interaction & Riveted Steampunk HUD:** Approaching interactive props triggers a soft Fresnel rim highlight and a screen-clamped `[E]` floating prompt pill. The HUD tracks HINEL-0 HP, Compute (with smooth tweened bars), and a live Cortex Status LED (grey untrained, teal balanced, blinking crimson overfit).
- **Dual-Tier Cross-Platform Graphics (`PlatformGraphics`):** Single codebase supporting PC GPU tiers (`PC Ultra`, `PC High`) and lightweight Mobile tiers (`Mobile Balanced`, `Mobile Lite`, plus `Simulate Mobile Mode` in the Pause Menu) via runtime `WorldEnvironment`, particle/LOD scaling, and a global `is_mobile_tier` shader fallback.
- **Storytelling & Study Tools:** Scrollable Dialogue Backlog (`[H]`), *Hinel's Notebook* ML Codex (`[N]`) with unlocked formulas and lab notes, Marta's Scrap Shop, and an Insight Research Tree.

## Play on PC (Godot 4.8)

Requires [Godot Engine 4.8 Standard](https://godotengine.org/) (installed via winget or standalone binary).

Launch directly from PowerShell on Windows:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/play-godot.ps1
```

Or open `godot/project.godot` in the Godot 4.8 editor and press **F5**.

### Tests & Tooling

```powershell
# Full Godot 4.8 verification suite (import, static check, GDScript/shader compile, 3D scene check, content validator, 56 unit tests, 41 integration tests)
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run-godot-tests.ps1

# Re-bake all 7 animated 3D expression portrait sheets (1536x1536 PNGs)
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/bake-portraits.ps1
```

## Controls

| Action | Keys / Mouse |
|---|---|
| Move | `W A S D` or Arrow keys |
| Dash (i-frames) | `Space` |
| Interact / Advance dialogue | `E` / `Enter` / `Left-Click` |
| Command HINEL-0 Strike | `J` / `Left-Click` (in combat) |
| Command HINEL-0 Shield | `K` (hold in combat) |
| Tactical Slow-Mo ML Workbench | `Tab` / `Right-Click` (in combat) |
| Hinel's Notebook (ML Codex) | `N` |
| Dialogue Backlog | `H` |
| Pause / Graphics Settings | `Esc` |

## Legacy Web Prototype (`v0.10`)

The original React + TypeScript turn-based prototype remains intact and tested:

```bash
npm install
npm run dev
```

Verification commands:

```bash
npm test                 # Vitest unit tests (19 tests)
npm run build            # TypeScript check + Vite production build
npm run validate-content # Zod schema & dialogue graph validation
```

## Project Structure

```text
godot/
  project.godot          Godot 4.8 Forward+ config, InputMap, autoloads, shader globals
  autoload/              PlatformGraphics, GameState, DialogueRunner, TimeController, AudioManager
  core/                  Deterministic RNG, condition evaluator, versioned SaveManager (v1->v3)
  systems/               Cortex ML (Prototype, Logistic, K-Means, metrics), combat math, progression
  content/               Chapter 1 JSON data (characters, dialogues, codex, enemies, items, syntax) + validator
  actors/                Articulated 3D rigs, PlayerHinel, CompanionHinel0, NPCs, bosses, interactables
  world/                 WorldRoot, HD-2D camera rig, steampunk props, 3 interconnected 3D zones
  combat/                Real-time ArenaController, seen/unseen telegraphs, Data Shards, 3D ML hologram
  ui/                    hud.tscn, SteampunkPanel, CortexStatusLed, AnimatedPortraitUI, Workbench, Codex, Gallery
  assets/                Procedural PBR & toon shaders, baked 3D portrait sheets, .glb drop-in folder
  tools/                 Reproducible 3D-to-2D portrait sprite sheet baker
  tests/                 Headless unit tests, shader compiler check, end-to-end integration runner
scripts/                 PowerShell launchers for play, full test suite, and 3D portrait baking
docs/                    Design docs, story canon, and original reference art
src/                     Legacy v0.10 React + TypeScript web prototype
```

## Versioning & Roadmap

Project versioning follows: `0.10` baseline -> `+1.00` major (`1.10`) -> `+0.10` minor (`1.20`) -> `+0.01` small fix (`1.21`).

- `v0.10`: Original React/TypeScript web prototype (Chapter 1 turn-based slice).
- `v1.10`: Full migration to Godot 4.8 Forward+ 3D, real-time + Slow-Mo ML combat, procedural PBR zones, and articulated cel-shaded 3D characters.
- `v1.20`: 3D-baked animated expression portraits across all UI, full humanized prose pass, diegetic proximity interaction, riveted Steampunk HUD with Cortex LED, Dual-Tier `PlatformGraphics` (PC GPU + Mobile Lite), adaptive `TouchControlsUI` + safe-area HUD, and Cross-Progression (`SaveManager` v4 with SHA-256 checksum, Supabase `CloudSyncManager`, and offline `HINEL4:` Transfer Codes).
- **Up next:** Chapter 2 (*Data Leakage & Validation Integrity*) and custom Blender `.glb` character imports. See [`docs/09-cross-platform-build.md`](docs/09-cross-platform-build.md) for Windows & Android export instructions.
