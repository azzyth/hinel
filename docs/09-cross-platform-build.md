# Cross-Platform Build & Export Guide (PC GPU + Mobile Lite)

HINEL uses a **single codebase, dual-tier** Godot 4.8 architecture inside `godot/`. Simulation logic (`core/`, `systems/`, `content/data/`) and 3D zone scenes (`world/zones/`) are shared identically across PC and Android; only `PlatformGraphics`, `TouchControlsUI`, and safe-area HUD layout adapt at runtime.

## 1. Windows Desktop Export (PC GPU - Forward+)

1. Open `godot/project.godot` in **Godot 4.8 Standard**.
2. Install the official Godot 4.8 Export Templates (`Editor -> Manage Export Templates`).
3. Open `Project -> Export -> Add... -> Windows Desktop`:
   - **Architecture:** `x86_64`
   - **Renderer:** `forward_plus` (Vulkan) — default in `project.godot`
   - **Graphics Tier at Runtime:** `PlatformGraphics` auto-selects `PC High` (or `PC Ultra (GPU)` via Pause Menu Settings) with full AgX tonemapping, SSAO/SSIL/SDFGI, Volumetric Fog, HDR Glow, and full-detail shaders (`is_mobile_tier = false`).
   - **Executable Output:** `build/windows/HINEL.exe`
4. CLI headless export (once `godot/export_presets.cfg` is created in the editor):
   ```powershell
   godot --headless --path godot --export-release "Windows Desktop" "../build/windows/HINEL.exe"
   ```

## 2. Android APK Export (Mobile Lite / Balanced)

1. Install **JDK 17+**, **Android SDK** (Platform 34+, Build-Tools, NDK), and configure paths under `Editor -> Editor Settings -> Export -> Android`.
2. In `Project -> Export -> Add... -> Android`:
   - **Architectures:** enable `arm64-v8a` (64-bit ARM64; optional `armeabi-v7a` only for legacy 32-bit devices).
   - **Rendering Method override (`rendering/renderer/rendering_method.mobile`):** `mobile` (Vulkan Mobile) or `gl_compatibility` (OpenGL ES 3) for widest mid/low-end phone GPU compatibility.
   - **Texture Compression:** enable **ETC2 / ASTC** (`rendering/textures/vram_compression/import_etc2_astc = true`) so baked 3D portrait sheets (`godot/assets/portraits_3d/*.png`) stay compact in mobile VRAM.
   - **Screen Orientation:** Landscape (`sensor_landscape`).
   - **Runtime Adaptation:** On Android (`OS.has_feature("android")`), `PlatformGraphics` automatically:
     - Sets `is_mobile_tier = true` globally (fast 3-step toon shading, skips vertex boil & screen-space halftone, simplifies procedural wall/floor noise).
     - Disables SDFGI, SSR, SSIL, SSAO, Volumetric Fog, and DoF; enables cheap exponential fog + boosted `ambient_light_energy`.
     - Scales viewport resolution to `0.85x` FSR (`Mobile Balanced`) or `0.75x` Bilinear (`Mobile Lite`), lowers `GPUParticles3D` `amount_ratio` to `0.25-0.30`, and enables `visibility_range_end` clutter LOD.
     - Activates `TouchControlsUI` (Virtual Thumbstick + Strike/Dash/Shield/Slow-Mo `[0.1x]` + contextual Interact button), safe-area notch insets, and `>= 48dp` touch targets in Cortex Workbench & Dialogue Box.
3. Testing Mobile mode on PC without an Android device:
   - Open Pause Menu (`Esc`) -> toggle **Simulate Mobile Mode (Test)** and switch **Graphics Tier** to `Mobile Balanced` or `Mobile Lite`.
4. CLI debug/release export (presets are pre-configured in `godot/export_presets.cfg` with `include_filter="*.json"`, ARM64+ARMv7, ETC2/ASTC, Sensor Landscape, and Mobile Vulkan renderer):
   ```powershell
   godot --headless --path godot --export-debug "Android" "../build/android/HINEL-v1.30-debug.apk"
   godot --headless --path godot --export-release "Android" "../build/android/HINEL-v1.30.apk"
   ```
5. **Automated GitHub Actions Android Debug APK:** Pushing to `main` or manually triggering `.github/workflows/android-apk.yml` in the GitHub **Actions** tab builds and uploads a ready-to-install `HINEL-v1.30-android-debug.apk` artifact directly on GitHub.

## 3. Cross-Progression Setup (PC <-> Mobile)

### Option A: Zero-Backend Portable Transfer Code (Offline)
No server required. Open **Cross-Save** on the Title Screen or Pause Menu:
1. On Device A: click **Copy Transfer Code** (generates a checksum-verified gzip + Base64 `HINEL4:...` string).
2. Send the code to Device B and click **Paste & Import Code** to resume at the exact zone, Cortex state, and story flags.

### Option B: Supabase Cloud Sync (Automatic Background Sync)
1. Create a `player_saves` table in Supabase SQL Editor:
   ```sql
   create table if not exists public.player_saves (
     user_id text primary key,
     save_json jsonb not null,
     updated_at_unix bigint not null,
     platform text not null,
     checksum text not null
   );
   ```
2. Provide credentials locally via `user://cloud_config.json` (never commit keys to Git) or environment variables (`HINEL_SUPABASE_URL`, `HINEL_SUPABASE_ANON_KEY`, `HINEL_USER_ID`):
   ```json
   {
     "supabase_url": "https://<your-project>.supabase.co",
     "supabase_anon_key": "<your-anon-key>",
     "user_id": "player-hinel-01"
   }
   ```
3. `CloudSyncManager` checks for newer cloud saves on Title Screen boot (with a side-by-side conflict resolution dialog when needed) and pushes saves asynchronously after Save Notebook, zone changes, and battle victories.

## 4. Verification Before Any Release

```powershell
# Godot 4.8 full headless test & validation suite
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run-godot-tests.ps1

# Legacy v0.10 web prototype checks
npm test
npm run build
npm run validate-content
```
