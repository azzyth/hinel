# Progress Log

## Session: 2026-10-24 — Sprite Bergerak 4 Arah

### Current Status
- **Phase:** 8 - Sprite Bergerak 4 Arah → **complete** (menunggu review visual)
- **Next:** Review sprite; pilih Phase 3, Phase 4, atau canon Bab 2
- **Plan ID:** `2026-10-21-hinel-framework`

### Actions Taken
1. Inspeksi grid sprite di tiga character sheet: 4 kolom frame × 4 baris arah, sel 100×135.
2. Uji crop + flood fill untuk menghapus latar panel; verifikasi transparansi di atas magenta.
3. Buat `scripts/extract-character-sprites.ps1` + `npm run extract-sprites`; hasil 3 sheet 400×540 transparan.
4. Buat `src/content/sprites.ts` + `CharacterSprite` (4 frame, 140 ms, arah ATAS/BAWAH/KIRI/KANAN).
5. Galeri: showcase Hinel di atas HINEL-0 + sprite kecil di setiap kartu.
6. Bob tampil sebagai sprite bergerak di Distrik Kuningan.
7. CSS showcase/room sprite/responsif; update `docs/06`, `docs/07`, `README`.
8. Update `.planning` (file ini, `task_plan.md`, `findings.md`).

### Baseline Terverifikasi
| Test | Expected | Actual | Status |
|------|----------|--------|--------|
| `npm run extract-sprites` | 3 sheet | 3 sheet 400×540 transparan | pass |
| `npm test` | semua lulus | 5 file / 19 test lulus | pass |
| `npm run build` | tsc + vite lulus | 94 modul, CSS 17.34 kB, JS 252.65 kB | pass |
| `npm run validate-content` | "Konten valid" | "Konten valid: skema dan referensi silang lolos." exit 0 | pass |
| `npm run lint` | bersih | exit 0 | pass |
| Smoke art (Chrome CDP) | sprite + galeri | 17/17 cek lulus, 0 exception, 0 console error | pass |
| Smoke Bab 1 (regresi) | alur lengkap | 21/21 cek lulus, 0 exception, 0 console error | pass |

### Hasil Visual
- 3 sprite sheet 4×4, latar transparan, tepi pixel tajam.
- Galeri menampilkan Hinel di atas HINEL-0 dengan walk loop menghadap bawah.
- Setiap kartu galeri punya sprite bergerak sendiri, termasuk Bob.
- Bob muncul sebagai sprite dekoratif di Distrik; interaksi tetap lewat hotspot.

### Errors
| Error | Resolution |
|-------|------------|
| Crop 115×135 memuat potongan frame tetangga | Perketat sel ke 100×135, grid kolom `155/260/365/470`, baris `635/770/905/1040` |
| Baris border panel ikut ter-ekstrak di dasar sheet | Hapus baris penuh + baris terisolasi di 60 px terbawah setelah komposisi |

### Session Handoff
- Review sprite di Galeri dan Distrik.
- Pilih pekerjaan berikutnya: Phase 3 (syntax aktif), Phase 4 (classifier alternatif + visualisasi), atau canon Bab 2.
- Jangan edit sheet asli; regenerasi dengan `npm run extract-sprites`. Baseline 19 test.

## Session: 2026-10-24 — Integrasi Art Karakter 8-bit

### Current Status
- **Phase:** 7 - Integrasi Art Karakter 8-bit → **complete** (menunggu review visual)
- **Next:** Review hasil visual; pilih Phase 3, Phase 4, atau canon Bab 2
- **Plan ID:** `2026-10-21-hinel-framework`

### Actions Taken
1. Inspeksi tiga character sheet di `docs/8bits visual/characters/` (1312×1199) dan `docs/07-art-prompts.md`.
2. Konfirmasi keputusan: potret + galeri, tiga karakter, surface dialog/judul/galeri.
3. Buat `scripts/extract-character-art.ps1` + `npm run extract-art`; crop `30,75,478,478`; hasil 6 potret (256/32) + 3 salinan sheet.
4. Buat `src/content/art.ts` (metadata, `portraitFor`, palet inti).
5. Integrasi potret ke dialog (line + choice), hero judul, dan `GalleryScreen` + scene `gallery` + lightbox.
6. Tambah CSS frame brass/pixelated/responsif; update `docs/06`, `docs/07`, `README`.
7. Update `.planning` (file ini, `task_plan.md`, `findings.md`).

### Baseline Terverifikasi
| Test | Expected | Actual | Status |
|------|----------|--------|--------|
| `npm run extract-art` | 3 karakter | 6 potret + 3 sheet | pass |
| `npm test` | semua lulus | 5 file / 19 test lulus | pass |
| `npm run build` | tsc + vite lulus | 92 modul, CSS 15.69 kB, JS 250.28 kB | pass |
| `npm run validate-content` | "Konten valid" | "Konten valid: skema dan referensi silang lolos." exit 0 | pass |
| `npm run lint` | bersih | exit 0 | pass |
| Smoke art (Chrome CDP) | potret + galeri | 11/11 cek lulus, 0 exception, 0 console error | pass |
| Smoke Bab 1 (regresi) | alur lengkap | 21/21 cek lulus, 0 exception, 0 console error | pass |

### Hasil Visual
- Potret crop bersih tanpa frame; wajah tidak terpotong.
- Dialog menampilkan potret speaker; choice memakai potret MC.
- Judul memakai hero Hinel 220px.
- Galeri menampilkan 3 sheet, 14 chip palet, lightbox 1312×1199.

### Errors
| Error | Resolution |
|-------|------------|
| Smoke art awal: cek potret Bob gagal | Test mengambil potret di node choice (MC), bukan awal dialog; pindahkan pengecekan. Aplikasi benar |
| Crop | Crop pertama sudah pas; tidak perlu kalibrasi ulang |

### Session Handoff
- Review potret, judul, dan galeri secara visual.
- Pilih pekerjaan berikutnya: Phase 3 (syntax aktif), Phase 4 (classifier alternatif + visualisasi), atau canon Bab 2.
- Jangan edit sheet asli; regenerasi dengan `npm run extract-art`. Baseline 19 test.

## Session: 2026-10-24 — Integrasi Cerita Bab 1 ("Beep Bop")

### Current Status
- **Phase:** 6 - Integrasi Cerita Bab 1 → **complete** (menunggu review canon/usulan)
- **Next:** Review field `[usulan]` Bab 1; pilih Phase 3, Phase 4, atau canon Bab 2
- **Plan ID:** `2026-10-21-hinel-framework`

### Actions Taken
1. Baca `docs/05-story-workshop.md` yang sudah diisi pemilik, lalu `.planning/{task_plan,findings,progress}`.
2. Konfirmasi 4 keputusan: HINEL-0 sebagai automaton, Syntax mid-boss + Shifter chapter boss, isi field kosong sebagai `[usulan]`, scope hanya Bab 1 playable.
3. Implementasi mesin kecil: `rewardFlag` pada `EnemyRewards`, auto-intro `intro-bab1`, starting repair kit, `getCurriculumSlot(level, flags)`, validator reachability/orphan/hotspot.
4. Tulis 8 dialog Bab 1, 5 karakter, 3 musuh, 2 reward teknik/syntax, 3 ruangan + hotspot berkondisi cerita.
5. Balance pass: smoke pertama gagal di Shifter; tambah `heal-robot` setelah Syntax dan turunkan Shifter ke 140 HP / ATK 8.
6. Sinkronkan `docs/00`, `03`, `04`, `05`, `06`, `07`, dan `README.md`.
7. Pertahankan sesi art prompts paralel; selaraskan `docs/07-art-prompts.md` ke canon (HINEL-0, `nf-syntax`, `nf-shifter`, `syntax-keys-of-regression`).
8. Update `.planning` (file ini, `task_plan.md`, `findings.md`).

### Baseline Terverifikasi
| Test | Expected | Actual | Status |
|------|----------|--------|--------|
| `npm test` | semua lulus | 5 file / 19 test lulus | pass |
| `npm run build` | tsc + vite lulus | 90 modul, bundle JS sekitar 245.9 kB | pass |
| `npm run validate-content` | "Konten valid" | "Konten valid: skema dan referensi silang lolos." exit 0 | pass |
| `npm run lint` | bersih | exit 0 | pass |
| Smoke Bab 1 (Chrome CDP) | alur lengkap | 21/21 cek lulus, 0 exception, 0 console error | pass |

### Story Decisions
- HINEL = **Highly Integrated Neural Explicit Life**.
- MC **Hinel Danka**; automaton **HINEL-0** (ciptaan pertama, pencipta–ciptaan belajar bersama).
- Bob the Slayer role `npc`; bisa melihat Negative Frontal; gaptek teknologi steam.
- Negative Frontal lahir dari pikiran negatif tentang dunia abstrak/matematika, muncul saat burnout.
- Linear; heroik, surealis, dark fantasy steampunk.
- Bab 1: **Syntax** (supervised learning/optimasi gradient) → **Shifter** (clustering).
- Flag: `story.bab1.intro-seen`, `bob-met`, `side-mob`, `syntax-defeated`, `shifter-defeated`, `complete`.

### Smoke Test (Chrome CDP)
- Intro auto-start → pilihan → hub; caption "Bab 1 — Beep Bop".
- Dialog HINEL-0, Distrik Kuningan, Bob + repair kit.
- Syntax: intro → battle → victory → `split_bersih()` → hotspot Shifter muncul.
- Shifter: intro → battle → victory → `keys_of_regression()` → caption "Bab 2".
- Simpan: flag `syntax-defeated`, `shifter-defeated`, `complete`, dan equipped syntax benar.

### Errors
| Error | Resolution |
|-------|------------|
| Smoke Shifter gagal (robot tumbang) | Tambah aksi `heal-robot` di `syntax-defeat`; turunkan Shifter ke 140 HP / ATK 8; ulangi smoke → lulus |
| `NODE_ENV=production` membuat devDependencies tidak terpasang | Jalankan `npm install --include=dev` |
| Sesi art prompts paralel muncul saat sesi cerita berjalan | Baca ulang planning, pertahankan sesi art, selaraskan `docs/07` ke canon |

### Session Handoff
- Review canon Bab 1 dan semua field `[usulan]` di `docs/05-story-workshop.md`.
- Pilih pekerjaan berikutnya: Phase 3 (syntax aktif), Phase 4 (classifier alternatif + visualisasi), atau canon Bab 2.
- Baseline 19 test; jangan ubah determinisme, save v2, atau lokasi konten tanpa test/migrasi.
- Toko, `syntax-early-stop`, `tech-kalibrasi`, dan `frame.speed` masih gap yang diketahui.

## Session: 2026-10-24 — Art prompts 8-bit (`docs/07-art-prompts.md`)

### Current Status
- **Phase:** (session terpisah, tidak mengubah fase task_plan)
- **Next:** Phase 2 - Sinkronisasi dokumen vs kode (task_plan tetap berlaku)
- **Plan ID:** `2026-10-21-hinel-framework` (plan approval: `~/.commandcode/plans/hinel-8bit-art-prompts.md`)

### Actions Taken
1. Baca seluruh `docs/00`–`06`, `AGENTS.md`, dan konten `src/content/` (characters, enemies, items, rooms) sebagai sumber visual.
2. Buat `docs/07-art-prompts.md`: Global Style Block + palet hex, 5 prompt karakter (Hinel Danka, Bob the Slayer, UNIT-0, Negative Frontal 2 fase, Boss Shifter 2 fase), 3 prompt background (workshop/district/dungeon), 5 prompt ikon item + tabel atribut (`item-repair-kit`, `item-compute-cell`, `keys-of-regression`, `scrap`, `insight`), ukuran sprite (portrait 32×32, sprite 24×24, boss 48×48, bg 256×224, ikon 16×16).
3. Sanity check baseline — kode tidak tersentuh.

### Baseline Terverifikasi (ulang)
| Test | Expected | Actual | Status |
|------|----------|--------|--------|
| `npm test` | semua lulus | 5 file / 19 test lulus | pass |
| `npm run validate-content` | "Konten valid" | "Konten valid: skema dan referensi silang lolos." exit 0 | pass |

### Catatan
- File baru hanya di `docs/`; tidak ada perubahan `src/**` → tidak ada risiko save/migrasi.
- Nama aset konsisten dengan ID konten; `keys-of-regression`, `scrap`, dan `insight` belum ada di `items.ts` (tabel atribut menunggu implementasi).
- Bagian "Yang perlu diputuskan bersama" di `07-art-prompts.md` menunggu keputusan pemilik.
- **Update 2026-10-24:** `keys_of_regression()` diimplementasikan sebagai hidden syntax `syntax-keys-of-regression`, bukan item; `docs/07` sudah diselaraskan dan nama UNIT-0 diganti HINEL-0.

## Session: 2026-10-21 — Penyiapan memori proyek (`/pwf`)

### Current Status
- **Phase:** 1 - Discovery & baseline → **complete**
- **Next:** Phase 2 - Sinkronisasi dokumen vs kode
- **Plan ID:** `2026-10-21-hinel-framework`

### Actions Taken
1. Cek root project dengan `dir /a`: tidak ada `task_plan.md`, tidak ada `.planning/`.
2. Baca `README.md`, `package.json`, `docs/00`–`06`, `.gitignore`, `tsconfig.json`, `vite.config.ts`.
3. Jalankan `init-session.ps1 "HINEL Framework"` → membuat `.planning/2026-10-21-hinel-framework/{task_plan,findings,progress}.md` dan mengarahkan `.planning/.active_plan`.
4. Recon menyeluruh `src/` + `scripts/` (struktur, ekspor, kontrak battle/cortex, save, validasi, test, gap, TODO, selisih docs vs kode).
5. Rekam baseline: `npm test`, `npm run build`, `npm run validate-content`.
6. Isi ketiga file planning: rencana fase, peta teknis, dan log sesi ini.

### Baseline Terverifikasi
| Test | Expected | Actual | Status |
|------|----------|--------|--------|
| `npm test` | semua lulus | 5 file / 19 test lulus (794 ms) | pass |
| `npm run build` | tsc + vite lulus | 89 modul, `dist/assets/index-8XRQ4-Js.js` 238.83 kB | pass |
| `npm run validate-content` | "Konten valid" | "Konten valid: skema dan referensi silang lolos." exit 0 | pass |

### Hasil Recon (ringkas — detail di `findings.md`)
- Arsitektur: `engine` (rng/flags/save), `systems` (battle/cortex/progression/economy/curriculum), `state` (store Zustand + dialog controller), `ui`, `content`, `data/schemas`.
- Determinisme kuat: `randomAt(seed, cursor)` satu-satunya RNG; `Math.random()` tidak ada di `src/`.
- Save v2, key `hinel.save`, migrasi 1→2 saja.
- Gap utama: toko tak dapat diakses; `syntax-early-stop` & `tech-kalibrasi` tak terjangkau; `getCurriculumSlot` mati (logika diduplikasi di `RoomScreen.tsx`); validator belum menegakkan reachability dialog; README salah menyebut `engine/{scene,dialogue,input,audio}` dan `systems/negafront`.
- Repo **belum** diinisialisasi sebagai git.

### Errors
| Error | Resolution |
|-------|------------|
| `git status` → "not a git repository" | Bukan repo git; baseline diverifikasi lewat test/build, bukan diff |
| Command gabungan build+validate exit 255 | PowerShell 5.1 membungkus stderr npm jadi `RemoteException`; dijalankan terpisah dan keduanya lulus |
| Output penuh CLIXML | Artefak mode `-NonInteractive`; diabaikan |

### Session Handoff
- Baca `findings.md` → bagian **Aturan yang tidak boleh dilanggar** di `task_plan.md`.
- Lanjutkan dari `## Next Step` di `task_plan.md` (Phase 2).
- Jangan mengubah kontrak determinisme, versi save, atau lokasi konten tanpa menambah migrasi/test.
- Sebelum mulai pekerjaan Fase 1, minta pemilik memilih Phase 3 (syntax aktif) atau Phase 4 (classifier alternatif).
