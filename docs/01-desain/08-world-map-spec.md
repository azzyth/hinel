# 08 — HINEL World Map, Dynamic Biome Atmosphere & VFX Architecture

> **Target Engine:** Godot 4.8 Standard (GDScript) · Single Codebase, Dual-Tier (`PC GPU Forward+` & `Mobile Lite`)
> **Art Direction:** Stylized Painterly 2.5D/3D Steampunk Diorama inspired by *Indivisible* (Kaanul bevelled stone & glowing teal energy tiles, lush emerald exterior forest with gnarled mossy roots, diagonal volumetric god-rays, rich foreground framing).

---

## 1. World Topology Graph (8 Regions)

HINEL is structured as a linear semi-open world linked by archway doors, a **Steam Railway**, **Teal Data Conduits**, and **Violet Void Rifts**.

```text
[Bengkel HINEL] <== (Road & Teal Conduit) ==> [Distrik Kuningan]
                                                   |         |
                       (Cellar Stairs / Rift) <----+         +-----> (South Steam Railway)
                                 |                                               |
                                 v                                               v
                          [Ruang Mental] <--- (Rail & Teal Conduit) ---> [Pelabuhan Data]
                                 |                                               |
                   (Root / Conduit Path)                                  (Forest Trail)
                                 |                                               |
                                 v                                               v
                        [Hutan Keputusan] <=================================> (Connected)
                                 |
                  (East Pipe Bridge & Railway)
                        |              |
                        v              v
               [Puncak Gradien]   [Benteng Besi]
                        |              |
               (Dimensional Rift) (Sea / Fortress Rail)
                        |              |
                        +------> [Pusat Frontal] <------+
```

### Region Summary Table

| # | Zone ID | Display Name | Chapter | ML Curriculum Focus | Unlock Flag | Atmosphere Preset | Status |
|---|---|---|---|---|---|---|---|
| 1 | `bengkel_hinel` | Bengkel HINEL | Ch. 1 (Hub) | Generalization, Sandbox Calibration | *(Always open)* | `warm_atelier` | Step 1 (Polished) |
| 2 | `distrik_kuningan` | Distrik Kuningan | Ch. 1 (Hub) | Exploration, Scrap Economy, Railway Hub | *(Always open)* | `neon_brass_city` | Step 1 (Expanded) |
| 3 | `ruang_mental` | Ruang Mental | Ch. 1 (Bosses) | Overfitting, Underfitting, Distribution Shift | *(Always open)* | `violet_chalk_void` | Step 1 (Upgraded) |
| 4 | `pelabuhan_data` | Pelabuhan Data | Ch. 2 | Data Cleaning, Missing Values, Outliers, Data Leakage | `story.bab1.complete` | `coastal_teal_mist` | Complete (Step 2) |
| 5 | `hutan_keputusan` | Hutan Keputusan | Ch. 3 | Decision Trees, Gini/Entropy, Pruning, Random Forest | `story.bab2.complete` | `emerald_wind_forest` | Complete (Step 3) |
| 6 | `puncak_gradien` | Puncak Gradien | Ch. 4 | Gradient Descent, Learning Rate, Momentum, Local Minima | `story.bab3.complete` | `alpine_sunset_shear` | Complete (Step 4) |
| 7 | `benteng_besi` | Benteng Besi | Ch. 5 | Neural Networks, Hidden Layers, Backpropagation, Bias + 5 WANTED ML Pioneers | `story.bab4.complete` | `forge_ash_industrial` | Complete (Step 5) |
| 8 | `pusat_frontal` | Pusat Frontal | Finale | Grand Synthesis — Generalization vs Memorization | `story.bab5.complete` | `cosmic_singularity` | Complete (Step 6) |

All zone definitions, portal links, spawn tags, unlock flags, map pin coordinates, and atmosphere profile paths live in `godot/content/data/zones.json` and are validated headlessly by `godot/content/content_validator.gd`.

---

## 2. Dynamic Biome Atmosphere & Wind Engine

### A. `BiomeAtmosphereProfile` (`res://world/atmosphere/biome_atmosphere_profile.gd`)
Data-driven `Resource` stored per zone in `res://world/atmosphere/profiles/<zone_id>.tres`:
- **Sky & Ambient:** `sky_top_color`, `sky_horizon_color`, `sky_ground_color`, `ambient_light_color`, `ambient_light_energy`
- **Key Sun Light:** `sun_color`, `sun_energy`, `sun_rotation_deg`
- **Fog & Volumetric Fog:** `fog_enabled`, `fog_light_color`, `fog_density`, `fog_aerial_perspective`, `volumetric_fog_density`, `volumetric_fog_albedo`, `volumetric_fog_emission`, `volumetric_fog_anisotropy`
- **Post-Processing & Color Grading:** `glow_intensity`, `glow_bloom`, `glow_hdr_threshold`, `adjustment_brightness`, `adjustment_contrast`, `adjustment_saturation`, `color_tint`
- **Wind & Surface Wetness:** `wind_direction`, `wind_strength`, `wind_gust_frequency`, `wind_gust_amplitude`, `biome_wetness`
- **God-Rays, VFX & Transitions:** `god_ray_color`, `god_ray_opacity`, `god_ray_angle`, `particle_preset_id`, `ambience_bus_track`, `transition_tint`, `transition_style` (`warm_fade`, `neon_shutter`, `leaf_gust`, `void_ripple`, `steam_curtain`, `alpine_mist`, `forge_embers`, `singularity_tear`)

### B. `BiomeAtmosphereManager` (`res://world/atmosphere/biome_atmosphere_manager.gd`)
Registered as an Autoload and called by `WorldRoot.load_zone(zone_id, spawn_id)`:
1. Triggers the themed **Transition Curtain** matching the destination biome.
2. Applies & smoothly tweens `WorldEnvironment` (keeping AgX tonemapping on PC, switching to Filmic/Linear + exponential fog on Mobile tiers) and updates the zone's `DirectionalLight3D` and Procedural Sky.
3. Updates Global Shader Parameters every frame with organic multi-sine gust modulation:
   - `global_wind_dir` (`vec2`)
   - `global_wind_strength` (`float`)
   - `biome_tint_color` (`vec3`)
   - `biome_wetness` (`float`)
4. Triggers ambient soundscape crossfade via `AudioManager.set_ambience_track(track_id)`.
5. Coordinates with `PlatformGraphics` for Dual-Tier particle & effect scaling:
   - `PC_ULTRA`: `1.00x` particle density, Volumetric Fog, SDFGI/SSR, depth-softened god-rays, full reflections.
   - `PC_HIGH`: `0.75x` particle density, Volumetric Fog, SSAO/SSIL, depth-softened god-rays.
   - `MOBILE_BALANCED`: `0.35x` particle density, Volumetric Fog/SSR/SDFGI off, exponential fog + lightweight additive god-ray planes + fake specular reflection.
   - `MOBILE_LITE`: `0.20x` particle density, minimal overdraw, lifted ambient energy for crisp readability on mobile screens.

### C. Reusable Biome Shader Kit (`res://assets/shaders/biome/`)
1. `wind_foliage.gdshader` — Height-masked vertex wind sway driven by `global_wind_dir` & `global_wind_strength`, with sunlit subsurface emerald backlight glow.
2. `god_ray_shaft.gdshader` — Diagonal sunbeam plane/cone with soft depth-buffer intersection fade (`hint_depth_texture` on PC; fast smooth edge fade on Mobile) + scrolling dust caustics.
3. `energy_crystal_tile.gdshader` — Kaanul-inspired bevelled stone/metal floor tiles inlaid with pulsing teal circuit/rune channels (`#3FBF9F`).
4. `neon_wet_surface.gdshader` — Wet cobblestone/brick street shader driven by `biome_wetness` puddle masks (roughness `0.08–0.18` in puddles for crisp cyan/magenta/amber SSR reflections on PC, with lightweight stylized multi-neon specular shimmer on Mobile).
5. `painterly_bevel_stone.gdshader` — Stylized faceted masonry with procedural bevel edges, ambient occlusion, and world-space top-projection (`dot(world_normal, UP)`) for automatic moss (forest) or snow (mountain) caps.

---

## 3. Per-Zone Atmosphere & Particle Targets (PC vs Mobile)

| Zone | Mood & Key Contrast | Wind Strength | Primary Particle Layers (PC Ultra / Mobile Lite) |
|---|---|---|---|
| `bengkel_hinel` | Warm Amber Atelier (`#FFD24A`) vs Cortex Teal (`#3FBF9F`) | `0.20` | Golden Sunbeam Dust (`350 / 70`), Pipe Valve Steam (`180 / 45`), Workbench Micro-Data (`90 / 20`) |
| `distrik_kuningan` | Steampunk-Neon Metropolis (Cyan `#22FFE5`, Magenta `#FF2E93`, Amber `#FFB833`, Wet `0.85`) | `0.45` | Neon Dust & Electric Embers (`600 / 120`), Urban Night Drizzle (`800 / 150`), Street Steam Vents (`250 / 60`), Burnout Aura (`120 / 28`) |
| `ruang_mental` | Surreal Violet Void (`#0B0514` → `#C44DFF`) & Kaanul Teal Crystals | `0.65` | Drifting Chalk Glyphs (`400 / 80`), Counter-Flow Violet/Teal Sparks (`700 / 150`), Floating Stone Debris MultiMesh |
| `pelabuhan_data` | Coastal Teal Mist & Warm Lighthouse Beam (Wet `0.70`) | `0.80` | Sea Spray & Mist (`500 / 100`), Glowing Teal Data Droplets (`360 / 72`), Funnel Cinders (`160 / 32`) |
| `hutan_keputusan` | Lush Emerald Clockwork Forest + Diagonal God-Rays (*Indivisible*) | `1.15` | Swirling Falling Leaves (`1500 / 300`), Sunbeam Spores/Pollen (`800 / 160`), Gust Wind Ribbons (`140 / 30`) |
| `puncak_gradien` | Crisp Alpine Cobalt-to-Peach Sunset & Wind Shear | `1.50` | Diagonal Driving Snow (`1400 / 280`), Ground Snow Drift (`420 / 84`), Observatory Wind Ribbons (`180 / 36`) |
| `benteng_besi` | Hellish Iron Forge (`#FF5428`) vs Cold Patrol Searchlights | `0.70` | Rising Furnace Embers (`1000 / 200`), Falling Dark Ash (`450 / 90`), Heavy Steam/Smoke Plumes (`300 / 60`) |
| `pusat_frontal` | Cosmic Magenta Singularity Vortex vs Pure HINEL-0 Teal | `1.35` | Orbital Crystal Shards (`1200 / 250`), Void Pull Ribbons & Counter-Sparks (`1200 / 220`), Dimensional Lightning Arcs |

---

## 4. World Map Fast Travel (`[M]`) & Persistence

- Pressing `M` (or clicking the `Map [M]` HUD button) opens the illustrated **World of HINEL** cartography overlay (`res://ui/world_map_ui.gd`) backed by `zones.json`.
- Nodes display their real-time status: **Locked** (padlock + requirement hint), **Discovered** (brass/teal pulse, clickable for Fast Travel when implemented), **Current** (gold compass ring), or **Completed** (emerald/teal check).
- `SaveManager` v4 persists `current_zone_id` (alongside `zone_id`), `spawn_id`, and `discovered_zones` while normalizing legacy hyphenated zone IDs (`bengkel-hinel` → `bengkel_hinel`) seamlessly.

---

## 5. Phased Execution Roadmap

1. **Step 1 (Active):** `docs/01-desain/08-world-map-spec.md`, `zones.json` + validator, `BiomeAtmosphereProfile`, `BiomeAtmosphereManager`, 5 biome shaders, 8 `.tres` atmosphere profiles, `world_root.gd` spawn/transition upgrade, World Map Overlay (`[M]`), and visual/atmosphere upgrade of all 3 Chapter 1 zones (`bengkel_hinel`, `distrik_kuningan`, `ruang_mental`).
2. **Step 2:** Build Zone 4 — `pelabuhan_data.tscn` (harbor docks, ironclad steamer, teal ocean shader, Leakage Valves puzzle).
3. **Step 3:** Build Zone 5 — `hutan_keputusan.tscn` (lush emerald clockwork forest, falling leaves, wind grass/flowers, gnarled roots over mossy bevelled stone, Indivisible god-rays, Binary Split puzzle).
4. **Step 4:** Build Zone 6 — `puncak_gradien.tscn` (terraced snow contours, alpine sunset, wind shear overshoot mechanic, brass observatory).
5. **Step 5:** Build Zone 7 — `benteng_besi.tscn` (furnace corridors, rising embers + ash, Backpropagation node puzzle).
6. **Step 6:** Build Zone 8 — `pusat_frontal.tscn` (animated cosmic singularity sky shader, orbital crystal shards, dimensional lightning, finale arena).
