# HINEL (`v1.40`)

![Version](https://img.shields.io/badge/Version-v1.40-brightgreen)
[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
![GDScript](https://img.shields.io/badge/GDScript-2.0-355570)
![Cross-Platform](https://img.shields.io/badge/Platform-PC%20Forward%2B%20%7C%20Android%20Mobile-C9A227)
[![Legacy Web](https://img.shields.io/badge/Legacy%20Web-v0.10%20React%20%2F%20TS-3178C6?logo=typescript&logoColor=white)](#legacy-web-prototype-v010)

**H**ighly **I**ntegrated **N**eural **E**xplicit **L**ife is a steampunk 3D action RPG built in Godot 4.8 about teaching an automaton to learn from noisy data. You play as **Hinel Danka**, a young mechanic in the Brass District, training his brass automaton **HINEL-0** to generalize to unseen patterns while confronting **Negative Frontals**, entities born from human burnout and blind optimization.

Current version: `v1.40` (Complete Story Phases 1–4 + 7 Core Crew, 12-Zone World w/ 4 Transitional Routes, Full ML Evolution Cortex, Constellation Skill Tree `[T]`, Single-Codebase Dual-Tier PC GPU + Android Mobile). The original browser prototype (`v0.10` in React + TypeScript) is preserved alongside it in `src/` as a reference.

## What's inside right now

- **12 Interconnected 3D Zones (8 Main Regions + 4 Biome-Blending Transitional Routes):**
  - Main regions: *Bengkel HINEL*, *Distrik Kuningan*, *Ruang Mental*, *Pelabuhan Data* (`Sludge-Mire`, `Leakage-Illusionist`), *Hutan Keputusan* (`Briar-Judge`, `Splintered-Self`), *Puncak Gradien* (`Overshoot-Stag`, `Vanishing-Gradient Wraith`), *Benteng Besi* (`False-Positive Phantom`, `Furnace Warden` + 5 WANTED ML Pioneers Reveal), and *Pusat Frontal* (4-Phase Colossal Finale `mc-negafront` *The Great Frontal*).
  - Transitional routes (smooth sloped walkable ramps): `jalur_kabut_akar` (Salt→Canopy), `jalur_lereng_angin` (Emerald→Rocky→Snow), `jalur_abu_besi` (Snow→Soot→Forge), and `jalur_celah_frontal` (Frost/Iron→Quiet Crew Camp→Singularity Rim).
- **Complete Story Phases 1–4 & 7 Core Crew (`CortexLink` Radio Banter):** Full English narrative (`59` dialogue scenes, `17` radio banters) following Hinel, HINEL-0, Bob, Marta, Nora, Tala, and Warden Kaelen from early burnout through the quiet pre-finale camp confessions and **2 ending branches** (`open-workshop` / `quiet-watch`) plus Phase IV peaceful acceptance (`generalize_grace()`).
- **Full Basic → Advanced ML Evolution & Constellation Skill Tree (`[T]`):**
  - **5 Real Deterministic Models:** `Prototype`, `Logistic Regression`, `Decision Tree (CART Gini + Pruning)`, `Random Forest (5-Tree Ensemble)`, and `Mini MLP (2→8→1 LeakyReLU/Sigmoid Backprop)` with selectable `SGD / Momentum / Adam` optimizers.
  - **5 Distinct Chapter Datasets** (`binary`, `noisy_harbor`, `xor_canopy`, `curved_basin`, `skewed_forge`) with 3-way `Train / Validation / Test` splits, `Log-Loss`, and `ROC-AUC`.
  - **23-Star Constellation Skill Tree `[T]`** (4 branches: *Data & Metrics*, *Classical & Trees*, *Optimization*, *Deep & Fairness*) tracking `Mk.I → Mk.VI` Evolution Tiers, Chapters, Bosses, Codex (`34` cards), Pioneer Notes (`5`), and Crew (`7`).
- **Stylized 3D Cel-Shaded Characters & 19 Animated 3D Portrait Sheets:** Articulated 3D rigs with 3-step cel shading, inverted-hull outlines, stepped 10 FPS boss motion, `.glb` auto-swap support (`godot/assets/models/<name>.glb`), and RTX-baked 6-expression × 6-frame animated portraits.
- **Android-Ready Dual-Tier Architecture & Cross-Progression:** Pre-configured `godot/export_presets.cfg` (`Android` ARM64/ARMv7 + `Windows Desktop`), automatic GitHub Actions Debug APK builds (`.github/workflows/android-apk.yml`), `SaveManager` v4 (SHA-256 checksum, `HINEL4:` Transfer Codes, optional Supabase `CloudSyncManager`), and `[M]` live 3D Miniature World Map (`WorldMapDiorama3D`, read-only navigation with `turbo123` Developer Mode unlock).

## Play on PC (Windows `.exe` or Godot 4.8)

**Fastest launch (standalone `.exe`, no editor needed):**

Run `build/windows/HINEL-v1.40.exe` (when exported locally with Godot 4.8 Windows Desktop preset — `build/` is gitignored).

**Or launch via Godot 4.8:** Requires [Godot Engine 4.8 Standard](https://godotengine.org/) (installed via winget or standalone binary).

Launch directly from PowerShell on Windows:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/play-godot.ps1
```

Or open `godot/project.godot` in the Godot 4.8 editor and press **F5**.

### Tests & Tooling

```powershell
# Full Godot 4.8 verification suite (import, static check, GDScript/shader compile, 3D scene check, content validator, 519 unit tests, 172 integration tests)
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run-godot-tests.ps1

# Re-bake all 19 animated 3D expression portrait sheets (1536x1536 PNGs)
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/bake-portraits.ps1
```

## Controls

| Action | Keys / Mouse |
|---|---|
| Move | `W A S D` or Arrow keys (Virtual Thumbstick on Android) |
| Dash (i-frames) | `Space` |
| Interact / Advance dialogue | `E` / `Enter` / `Left-Click` |
| Command HINEL-0 Strike | `J` / `Left-Click` (in combat) |
| Command HINEL-0 Shield | `K` (hold in combat) |
| Tactical Slow-Mo ML Workbench | `Tab` / `Right-Click` (in combat) |
| World Map & Navigation (12 Zones) | `M` |
| Constellation Skill Tree (`Mk.I -> Mk.VI`) | `T` |
| Hinel's Notebook (ML Codex, 34 cards) | `N` |
| Dialogue Backlog | `H` |
| Pause / Graphics & Mobile Settings | `Esc` |

## Android Testing (APK Download or Local Export)

1. **Direct GitHub Actions APK:** Open the **Actions** tab on GitHub -> **Build Android Debug APK (Godot 4.8)** -> download the `HINEL-v1.40-android-debug-apk` artifact and install on Android.
2. **Local Godot 4.8 Export:** Open `godot/project.godot` -> `Project -> Export -> Android` (pre-configured in `godot/export_presets.cfg` with ARM64/ARMv7, Mobile Vulkan renderer, ETC2/ASTC compression, Sensor Landscape, and `*.json` data packing). See [`docs/04-roadmap-mobile-pc/09-cross-platform-build.md`](docs/04-roadmap-mobile-pc/09-cross-platform-build.md).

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

## Quick Folder Guide

| Folder | Status | Purpose |
|---|---|---|
| `godot/` | **Active (`v1.40`)** | Main Godot 4.8 3D game (code, scenes, shaders, JSON data, tests) |
| `build/` | Generated (gitignored) | Local exported builds (e.g. `build/windows/HINEL-v1.40.exe`) |
| `docs/` | Active + Ref | Grouped docs: `01-desain/`, `02-cerita/`, `03-combat/`, `04-roadmap-mobile-pc/`, raw art ([index](docs/README.md)) |
| `ai-context/` | Generated (gitignored) | Ready-to-upload AI context packs (`01-wajib/`..`05-roadmap-mobile-pc/`) synced via `scripts/sync-ai-context.ps1` |
| `.planning/` | Active | File-based planning & session logs (`task_plan.md`, `findings.md`, `progress.md`) |
| `scripts/` | Active + Legacy | PowerShell launchers (`play-godot.ps1`, `run-godot-tests.ps1`, `bake-portraits.ps1`) & content/art scripts |
| `.github/` | Active | GitHub Actions CI (`android-apk.yml` auto-builds Android Debug APK) |
| `src/`, `public/`, `package.json`, `vite.config.ts`, `tsconfig.json`, `eslint.config.js`, `index.html` | Legacy (`v0.10`) | Original React/TS web prototype kept at root so `npm test` & `npm run build` still work |
| `.agents/`, `.commandcode/` | Tooling | Local AI agent skills & editor notes |

## Project Structure

```text
godot/
  project.godot          Godot 4.8 Forward+ config, InputMap, autoloads, shader globals
  export_presets.cfg     Windows Desktop (.exe) & Android (APK) export presets
  autoload/              PlatformGraphics, GameState, DialogueRunner, TimeController, AudioManager
  core/                  Deterministic RNG, condition evaluator, SaveManager (v1->v4 + SHA-256), CloudSyncManager
  systems/               Cortex ML (Prototype, Logistic, K-Means, metrics), combat math, progression
  content/               Data-driven JSON (characters, dialogues, codex, zones, enemies, items, syntax) + validator
  actors/                Articulated 3D rigs, PlayerHinel, CompanionHinel0, NPCs, bosses, interactables
  world/                 WorldRoot, HD-2D camera rig, BiomeAtmosphereManager, props, 8 interconnected 3D zones
  combat/                Real-time ArenaController, seen/unseen telegraphs, Data Shards, 3D ML hologram
  ui/                    hud.tscn, TouchControls, WorldMapDiorama3D, Workbench, Codex, Gallery, SyncModal
  assets/                Procedural PBR, toon & 10 biome shaders, baked 3D portrait sheets, .glb drop-in folder
  tools/                 Reproducible 3D-to-2D portrait sprite sheet baker
  tests/                 Headless unit tests, shader compiler check, end-to-end integration runner, zone shots
scripts/                 PowerShell launchers for play, full test suite, portrait baking & legacy extraction
docs/                    Index (README.md), design docs, world/build specs, and original reference art
src/                     Legacy v0.10 React + TypeScript web prototype
```

## Versioning & Roadmap

Project versioning follows: `0.10` baseline -> `+1.00` major (`1.10`) -> `+0.10` minor (`1.20`) -> `+0.01` small fix (`1.21`).

- `v0.10`: Original React/TypeScript web prototype (Chapter 1 turn-based slice).
- `v1.10`: Full migration to Godot 4.8 Forward+ 3D, real-time + Slow-Mo ML combat, procedural PBR zones, and articulated cel-shaded 3D characters.
- `v1.20`: 3D-baked animated expression portraits across all UI, full humanized prose pass, diegetic proximity interaction, riveted Steampunk HUD with Cortex LED, Dual-Tier `PlatformGraphics` (PC GPU + Mobile Lite), adaptive `TouchControlsUI` + safe-area HUD, and Cross-Progression (`SaveManager` v4 with SHA-256 checksum, Supabase `CloudSyncManager`, and offline `HINEL4:` Transfer Codes).
- `v1.30`: Complete 8-Region World of HINEL (`bengkel_hinel`, `distrik_kuningan`, `ruang_mental`, `pelabuhan_data`, `hutan_keputusan`, `puncak_gradien`, `benteng_besi` + 5 WANTED ML Pioneers Wall, `pusat_frontal` Finale), Dynamic `BiomeAtmosphereManager` + Wind Engine + 10 biome shaders, World Map & Fast Travel (`[M]`), and Android-ready export preset + GitHub Actions Debug APK builder.
- `v1.31`: Replaced static AI map image with a live 3D Miniature Diorama Map (`WorldMapDiorama3D` inside `SubViewport`, built 100% from HINEL's 3D procedural props & shaders) and added Developer Access password unlock inside the World Map (`[M]`) so developers can jump straight to any of the 8 zones during testing. See [`docs/01-desain/08-world-map-spec.md`](docs/01-desain/08-world-map-spec.md) and [`docs/04-roadmap-mobile-pc/09-cross-platform-build.md`](docs/04-roadmap-mobile-pc/09-cross-platform-build.md).
- `v1.40`: Full Story Expansion Phases 1–4 (Nora, Tala, Warden Kaelen, 5 ML Pioneers reveal, `jalur_celah_frontal` quiet camp confessions, 4-phase `mc-negafront` finale with peaceful `generalize_grace()` resolution & 2 endings, `59` dialogue scenes, `17` `CortexLink` banters, `19` baked 3D portrait sheets), 4 biome-blending transitional sub-maps with walkable sloped ramps, Full Basic→Advanced ML Evolution (`DecisionTreeClassifier`, `RandomForestClassifier`, `MiniMlpClassifier`, SGD/Momentum/Adam, 5 chapter dataset patterns, 3-way Train/Val/Test + Log-Loss + ROC-AUC, `34` Codex entries), and 23-star Constellation Skill Tree `[T]` (`Mk.I → Mk.VI`). Fixed top-bar HUD clipping on 1280×720.
