param()

$ErrorActionPreference = "Stop"

$Root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$OutRoot = Join-Path $Root "ai-context"

if (Test-Path $OutRoot) {
  Remove-Item -Path $OutRoot -Recurse -Force
}

$Groups = [ordered]@{
  "01-wajib" = @(
    "README.md",
    "AGENTS.md",
    ".planning/2026-12-29-hinel-godot-3d/task_plan.md",
    ".planning/2026-12-29-hinel-godot-3d/findings.md",
    ".planning/2026-12-29-hinel-godot-3d/progress.md"
  )
  "02-desain" = @(
    "docs/01-desain/07-art-prompts.md",
    "docs/01-desain/08-world-map-spec.md",
    "godot/content/data/zones.json"
  )
  "03-cerita" = @(
    "docs/02-cerita/00-vision.md",
    "docs/02-cerita/04-content-pipeline.md",
    "docs/02-cerita/05-story-workshop.md",
    "godot/content/data/characters.json",
    "godot/content/data/curriculum.json",
    "godot/content/data/codex.json",
    "godot/content/data/dialogues.json"
  )
  "04-combat" = @(
    "docs/03-combat/01-systems.md",
    "docs/03-combat/02-cortex.md",
    "docs/03-combat/03-battle.md",
    "godot/content/data/enemies.json",
    "godot/content/data/syntax.json",
    "godot/content/data/techniques.json",
    "godot/content/data/items.json"
  )
  "05-roadmap-mobile-pc" = @(
    "docs/04-roadmap-mobile-pc/06-roadmap.md",
    "docs/04-roadmap-mobile-pc/09-cross-platform-build.md",
    "godot/export_presets.cfg"
  )
}

foreach ($GroupName in $Groups.Keys) {
  $TargetDir = Join-Path $OutRoot $GroupName
  New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
  foreach ($RelPath in $Groups[$GroupName]) {
    $Src = Join-Path $Root ($RelPath -replace '/', '\')
    if (-not (Test-Path $Src)) {
      throw "Missing source file: $RelPath"
    }
    Copy-Item -Path $Src -Destination (Join-Path $TargetDir (Split-Path $Src -Leaf)) -Force
  }
}

$ReadmeText = @"
# AI Brainstorming Context Packs (Auto-Generated)

Folder ini berisi **salinan read-only** file proyek yang dikelompokkan supaya tinggal drag-and-drop ke AI tanpa memindahkan file asli Godot.

- ``01-wajib/`` — Paket wajib (progres ``v1.31``, arsitektur, aturan proyek)
- ``02-desain/`` — Desain dunia, art direction, spesifikasi 8 zona, ``zones.json``
- ``03-cerita/`` — Visi cerita, karakter, kurikulum ML, codex, dialog JSON
- ``04-combat/`` — Sistem combat, Cortex ML, battle, enemies/syntax/techniques/items JSON
- ``05-roadmap-mobile-pc/`` — Roadmap, build Android/PC, ``export_presets.cfg``

**Jangan edit file di sini** — edit file aslinya di ``godot/``, ``docs/``, atau ``.planning/``, lalu jalankan ulang:

``````powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sync-ai-context.ps1
``````
"@

Set-Content -Path (Join-Path $OutRoot "README.md") -Value $ReadmeText -Encoding UTF8

Write-Output "=== ai-context synced ==="
foreach ($GroupName in $Groups.Keys) {
  $Files = Get-ChildItem (Join-Path $OutRoot $GroupName) -File
  $TotalKB = [math]::Round((($Files | Measure-Object -Property Length -Sum).Sum) / 1KB, 1)
  Write-Output ("  {0,-22} {1} files ({2} KB)" -f $GroupName, $Files.Count, $TotalKB)
}
