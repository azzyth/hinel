# Dokumentasi HINEL (`docs/`)

Dokumen dikelompokkan per topik agar mudah dicari dan dikirim ke AI tanpa mengubah path runtime `godot/`.

## Struktur Folder
- **`01-desain/`** — Desain dunia, bioma, puzzle, dan referensi art
  - [`08-world-map-spec.md`](01-desain/08-world-map-spec.md)
  - [`07-art-prompts.md`](01-desain/07-art-prompts.md)
- **`02-cerita/`** — Visi, pipeline konten, dan kanon cerita
  - [`00-vision.md`](02-cerita/00-vision.md)
  - [`04-content-pipeline.md`](02-cerita/04-content-pipeline.md)
  - [`05-story-workshop.md`](02-cerita/05-story-workshop.md)
- **`03-combat/`** — Sistem inti, Cortex ML, dan mekanik pertarungan
  - [`01-systems.md`](03-combat/01-systems.md)
  - [`02-cortex.md`](03-combat/02-cortex.md)
  - [`03-battle.md`](03-combat/03-battle.md)
- **`04-roadmap-mobile-pc/`** — Roadmap, build Android APK & PC `.exe`, Cloud Sync
  - [`06-roadmap.md`](04-roadmap-mobile-pc/06-roadmap.md)
  - [`09-cross-platform-build.md`](04-roadmap-mobile-pc/09-cross-platform-build.md)
- **`8bits visual/`** — Aset mentah referensi karakter & environment (**jangan diubah langsung**)

## Folder Upload AI Siap Pakai (`ai-context/`)
Agar bisa langsung drag-and-drop paket **Wajib / Desain / Cerita / Combat / Roadmap Mobile & PC** (lengkap dengan file `.json` dari `godot/content/data/` dan `export_presets.cfg`) **tanpa memindahkan file Godot**:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sync-ai-context.ps1
```

Hasilnya muncul di `ai-context/` (gitignored, salinan read-only):
- `ai-context/01-wajib/`
- `ai-context/02-desain/`
- `ai-context/03-cerita/`
- `ai-context/04-combat/`
- `ai-context/05-roadmap-mobile-pc/`
