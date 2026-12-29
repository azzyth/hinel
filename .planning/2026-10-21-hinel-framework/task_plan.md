# Task Plan: HINEL — Steampunk RPG Framework (persistent project memory)

> Plan ID: `2026-10-21-hinel-framework`
> Active pointer: `.planning/.active_plan`
> Tujuan file ini: model/agen berikutnya langsung paham kondisi repo, aturan yang tidak boleh dilanggar, dan langkah berikutnya.

## Goal
Menjaga HINEL tetap bisa dilanjutkan tanpa kehilangan konteks: peta kode, kontrak inti, baseline hijau, dan urutan pekerjaan. Sejak 2026-10-24, **Bab 1 "Beep Bop" sudah terintegrasi dan playable**, **karakter 8-bit tampil di dialog, judul, dan galeri**, dan **sprite bergerak 4 arah sudah dianimasikan di galeri serta Bob di Distrik**.

## Next Step
Review hasil visual (potret + sprite bergerak) dan canon Bab 1; lalu pilih workstream berikutnya: Phase 3 (syntax aktif), Phase 4 (classifier alternatif + visualisasi), atau mulai canon Bab 2.

## Current Phase
Phase 8 — complete (menunggu review visual pemilik)

## Phases

### Phase 1: Discovery & baseline
- [x] Baca `README.md`, `package.json`, `docs/00`–`07`, config (`vite.config.ts`, `tsconfig.json`, `.gitignore`)
- [x] Petakan seluruh `src/` dan `scripts/` (hasil lengkap di `findings.md`)
- [x] Rekam baseline: 19 test lulus, `npm run build` lulus, `npm run validate-content` lulus
- **Status:** complete

### Phase 2: Sinkronisasi dokumen vs kode
- [x] `README.md`: struktur folder sesuai kode nyata (`engine/{flags,rng,save}`, `state/`, `systems/`, `content/`, `data/schemas/`)
- [x] `docs/03-battle.md`: formula damage + `clamp(0.05, 0.99)` + bonus teknik `validation-bonus` + `rewardFlag`
- [x] `docs/04-content-pipeline.md`: validator menegakkan reachability `end`, orphan, dan hotspot duplikat
- [x] `docs/00-vision.md` dan `docs/05-story-workshop.md`: canon Bab 1
- [x] Jalankan ulang test + build + validate-content
- **Status:** complete (2026-10-24)

### Phase 3: Fase 1 — Kedalaman sistem, gelombang A (usulan, butuh konfirmasi pemilik)
- [ ] Syntax aktif: `early_stop()` sebagai aksi pertempuran (bukan hanya hadiah pasif), `split_bersih()` tetap sebagai bonus regularisasi
- [ ] Pohon teknik + pembelian insight (memakai `player.insight` yang sudah ada tetapi belum dibelanjakan)
- [ ] Buka akses `syntax-early-stop` dan `tech-kalibrasi` (saat ini reserved, tidak diberikan musuh mana pun)
- [ ] Tambah test untuk tiap efek syntax/teknik
- **Status:** pending

### Phase 4: Fase 1 — Kedalaman sistem, gelombang B (usulan, butuh konfirmasi pemilik)
- [ ] Implementasi `Classifier` alternatif (logistic regression atau decision tree) di balik interface `src/systems/cortex/classifier.ts`
- [ ] Pastikan `trainCortex`/`computeCortexMetrics` tidak bergantung pada `PrototypeClassifier`
- [ ] Visualisasi decision boundary di layar Korteks (murni presentasi, tidak mengubah state)
- [ ] Tambah test determinisme untuk classifier baru
- **Status:** pending

### Phase 5: Verifikasi & delivery (untuk Phase 3/4)
- [ ] `npm test` (baseline + test baru) lulus
- [ ] `npm run build` (tsc `--noEmit` + vite) lulus
- [ ] `npm run validate-content` melaporkan "Konten valid"
- [ ] Update `progress.md` dan `findings.md`
- **Status:** pending (verifikasi gelombang Bab 1 dilakukan di Phase 6)

### Phase 6: Integrasi Cerita Bab 1 "Beep Bop"
- [x] Canon Bab 1: HINEL acronym, Hinel Danka, HINEL-0, Bob the Slayer, Negative Frontal, linear, tone
- [x] `rewardFlag` pada `EnemyRewards` + aplikasi di battle + test
- [x] Karakter, musuh, teknik, syntax, curriculum, ruangan, dan 8 dialog Bab 1
- [x] Dua boss: `nf-syntax` (mid-boss) dan `nf-shifter` (chapter boss) + hadiah + flag
- [x] Validasi konten: reachability `end`, orphan, hotspot duplikat
- [x] Balance pass: Scrap Hound 70 HP; Syntax 110 HP/ATK 8; Shifter 140 HP/ATK 8; heal 50% setelah Syntax
- [x] Dokumentasi: `00`, `03`, `04`, `05`, `06`, `07`, `README`
- [x] `.planning` diperbarui (task_plan, findings, progress) dengan sesi art prompts tetap utuh
- [x] Verifikasi: `npm test` 19/19, `npm run build`, `npm run validate-content`, `npm run lint`, smoke Bab 1 21/21
- **Status:** complete (menunggu review canon/usulan pemilik)

### Phase 7: Integrasi Art Karakter 8-bit
- [x] Ekstraksi potret 256×256 + 32×32 dari 3 character sheet (crop 30,75,478,478)
- [x] Salin sheet lengkap ke `public/assets/character-sheets/`
- [x] `src/content/art.ts` + `portraitFor()` + palet inti
- [x] Potret di dialog (line + choice), hero layar judul, dan scene galeri
- [x] Galeri Karakter: 3 kartu, preview sheet, lightbox, tutup via Escape
- [x] CSS frame brass, pixelated rendering, responsif
- [x] Dokumentasi `docs/06`, `docs/07`, `README`
- [x] Verifikasi: `npm run extract-art`, smoke art 11/11, smoke Bab 1 21/21, test/build/validate/lint lulus
- **Status:** complete (menunggu review visual pemilik)

### Phase 8: Sprite Bergerak 4 Arah
- [x] Ekstraksi 3 sprite sheet 4×4 (16 frame) dari grid sheet; sel 100×135
- [x] Latar panel dihapus dengan flood fill; border bawah dibersihkan
- [x] `src/content/sprites.ts` + `CharacterSprite` (walk loop 140 ms, arah)
- [x] Galeri: showcase Hinel di atas HINEL-0 + sprite kecil di setiap kartu
- [x] Bob tampil sebagai sprite bergerak di Distrik Kuningan
- [x] Dokumentasi `docs/06`, `docs/07`, `README`; script `npm run extract-sprites`
- [x] Verifikasi: extract-sprites, smoke art 17/17, smoke Bab 1 21/21, test/build/validate/lint
- **Status:** complete (menunggu review visual pemilik)

## Keputusan yang menunggu pemilik
- Review field `[usulan]` Bab 1: fase Syntax, frasa kunci Shifter, detail balance, dan judul "Beep Bop".
- Pilih workstream berikutnya: **Phase 3** (syntax aktif), **Phase 4** (classifier alternatif + visualisasi), atau **canon Bab 2**.
- Konfirmasi akhir frekuensi istilah English di UI/teks (asumsi saat ini: narasi Indonesia + istilah ML English).

## Decisions Made
| Decision | Rationale |
|----------|-----------|
| Plan dibuat sebagai named plan `.planning/2026-10-21-hinel-framework`, bukan file di root | Sesi paralel bisa pin `PLAN_ID`/`PWF_PLAN_ROOT`; root plan hanya mode legacy |
| Dokumen tidak diubah pada sesi penyiapan awal | Perubahan isi dimasukkan ke Phase 2 agar bisa direview terpisah |
| Phase 3–4 ditandai "butuh konfirmasi pemilik" | Roadmap mencantumkan keduanya, tapi urutan prioritas belum diputuskan |
| Semua temuan taruh di `findings.md`, bukan di file ini | `task_plan.md` di-inject hook; isi panjang sebaiknya di findings |
| HINEL = **Highly Integrated Neural Explicit Life** | Keputusan pemilik di story workshop |
| MC = **Hinel Danka**; automaton = **HINEL-0** | Keputusan pemilik; hubungan pencipta–ciptaan |
| Bab 1 = **Syntax** (mid-boss) → **Shifter** (chapter boss) | Keputusan pemilik; dua konsep ML (supervised/gradient, clustering) |
| Cerita **linear**, nada heroik/surealis/dark fantasy steampunk | Keputusan pemilik |
| `rewardFlag` ditambahkan ke `EnemyRewards` | Flag cerita harus bisa diset saat menang tanpa memaksa dialog |
| New game auto-membuka `intro-bab1` | Bab 1 harus terasa sebagai chapter, bukan hub kosong |
| `getCurriculumSlot(level, flags)` | Menghapus duplikasi clamp di `RoomScreen` dan menyelaraskan caption dengan progres cerita |
| Balance Shifter diturunkan + heal setelah Syntax | Smoke test pertama membuktikan Shifter tidak terkalahkan dengan kit yang tersedia |
| Sesi art prompts paralel dipertahankan | `docs/07-art-prompts.md` sudah ada; hanya diselaraskan ke canon (HINEL-0, nf-syntax, nf-shifter) |
| Visual karakter memakai sheet pemilik, bukan redraw | Gaya dan palet konsisten; sheet di `docs/8bits visual/` adalah sumber canon |
| Crop potret X=30, Y=75, W=478, H=478 → 256/32 | Area dalam frame; 32 sesuai docs, 256 untuk UI |
| Surface potret: dialog, judul, galeri | Sesuai pilihan pemilik; UI tidak dipenuhi potret |
| Scene galeri + lightbox | Sheet lengkap tetap dapat dilihat tanpa memenuhi layout utama |
| Sprite sheet 4×4, sel 100×135 | Label sheet "24×24" tidak literal; 100×135 menjaga proporsi karakter |
| Walk loop 4 frame @140 ms, default BAWAH | Animasi ringan; arah lain tetap tersedia di sheet |
| Showcase Hinel di atas HINEL-0 | Sesuai permintaan pemilik; kartu galeri tetap menampilkan sheet |
| Bob tampil di Distrik | Permintaan pemilik; sprite dekoratif, interaksi tetap lewat hotspot |
| Latar sprite dibuat transparan | Sprite bisa berdiri di atas room art tanpa kotak panel |

## Artefak sesi paralel
- `docs/07-art-prompts.md` — prompt aset 8-bit (dibuat sesi 2026-10-24). Tidak mengubah `src/**`; sudah diselaraskan dengan canon Bab 1.
- `public/assets/characters/*` dan `public/assets/character-sheets/*` — hasil ekstraksi potret dan salinan sheet; metadata di `src/content/art.ts`.
- `public/assets/sprites/*` — 3 sprite sheet 4×4 (400×540, transparan); metadata di `src/content/sprites.ts`; komponen `src/ui/components/CharacterSprite.tsx`.

## Errors Encountered
| Error | Attempt | Resolution |
|-------|---------|------------|
| `git status` → "not a git repository" | 1 | Bukan repo git; jangan andalkan `git diff`/checkpoint. Baseline diverifikasi lewat test/build |
| Command gabungan `npm run build; npm run validate-content \| Select-Object -Last` exit 255 | 1 | Bukan kegagalan build: stderr npm dibungkus `RemoteException` oleh PowerShell 5.1. Dijalankan terpisah |
| Output PowerShell penuh CLIXML | 1 | Artefak `-NonInteractive`; abaikan, baca teks hasil saja |
| `NODE_ENV=production` membuat `npm install` melewati devDependencies | 1 | Gunakan `npm install --include=dev` |
| Shifter tidak terkalahkan pada smoke pertama | 1 | Tambah aksi `heal-robot` di `syntax-defeat`; turunkan Shifter ke 140 HP / ATK 8 |
| Sesi art prompts muncul saat sesi cerita berjalan | 1 | Baca ulang planning, pertahankan sesi art, selaraskan `docs/07` ke canon |
| Smoke art: cek potret Bob gagal | 1 | Test mengambil potret di node choice (MC), bukan awal dialog Bob; pindahkan pengecekan. Aplikasi benar |
| Crop sprite 115×135 memuat frame tetangga | 1 | Perketat sel ke 100×135 dengan grid 155/260/365/470 dan 635/770/905/1040 |
| Border panel ikut ter-ekstrak di dasar sheet | 1 | Hapus baris penuh + baris terisolasi di 60 px terbawah setelah komposisi |

## Aturan yang tidak boleh dilanggar (ringkas)
1. Keacakan hanya lewat `randomAt(seed, cursor)` — tidak ada `Math.random()` di `src/`.
2. Konten hanya di `src/content/`; bab yang belum ditulis memakai `// TODO(story):`.
3. Save `SAVE_VERSION = 2`, key `localStorage['hinel.save']`, perubahan bentuk wajib lewat rantai migrasi.
4. Fase pertama setiap musuh harus `atHpPercent: 1` (dicek validator).
5. Simpul aksi dialog dieksekusi otomatis dengan batas 100 langkah.
6. Aturan permainan adalah fungsi murni `(state, input) => state` di `src/systems/`; efek samping hanya di `src/state/`.
7. `rewardFlag` hanya menyimpan flag cerita; jangan memakai efek samping lain di resolver pertempuran.
8. ID konten yang mungkin tersimpan di save (musuh, teknik, syntax, item) tidak dihapus tanpa alasan; ID reserved boleh tetap ada.
9. Sheet asli di `docs/8bits visual/` tidak boleh diedit; regenerasi potret dengan `npm run extract-art`.
10. Potret UI memakai aset 256; aset 32 disimpan untuk kebutuhan docs/sprite.
11. Sprite memakai grid 4×4 dengan sel 100×135; regenerasi dengan `npm run extract-sprites`; jangan hapus transparansi.
12. Animasi sprite memakai 4 frame @140 ms; default arah BAWAH untuk UI saat ini.
