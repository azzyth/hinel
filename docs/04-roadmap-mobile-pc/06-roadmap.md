# 06 — Roadmap

## Selesai pada fase ini

- Scaffold Vite + React + TypeScript, ESLint, Prettier, Vitest.
- Tema steampunk dan komponen UI dasar.
- Scene stack, dialog, flag, save + migrasi, RNG deterministik.
- Simulasi korteks dengan metrik nyata.
- Pertempuran turn-based, hadiah, progresi, ekonomi dasar.
- Konten placeholder + validasi Zod + lint referensi.
- Test untuk korteks, pertempuran, save, kondisi, dan konten.

## Status cerita (2026-10-24)

- **Bab 1 — "Beep Bop" terintegrasi dan playable.**
- Canon: Hinel Danka, HINEL-0, Bob the Slayer, Syntax, Shifter.
- Bab 2 dan seterusnya masih roadmap; kontennya belum ditulis.

## Fase berikutnya

### Fase 1 — Kedalaman sistem
- Syntax aktif (feature engineering, early stopping sebagai aksi).
- Pohon teknik dan pembelian insight.
- Tipe model alternatif di balik interface `Classifier`.
- Visualisasi decision boundary.

### Fase 2 — Eksplorasi
- Peta distrik, beberapa ruangan per bab.
- NPC dengan dialog bercabang.
- Manifestasi Negative Frontal yang memengaruhi ruangan, bukan hanya pertempuran.
- Toko dan ekonomi scrap.

### Fase 3 — Presentasi
- [x] Prompt aset 8-bit tersedia di `docs/01-desain/07-art-prompts.md` (karakter, latar, item).
- [x] Potret karakter 8-bit (Hinel, HINEL-0, Bob) di dialog, judul, dan galeri.
- [x] Galeri Karakter + lightbox sheet lengkap.
- [x] Sprite bergerak 4 arah (Hinel, HINEL-0, Bob) + animasi di galeri dan Bob di Distrik.
- [ ] Ilustrasi ruangan dan portrait tambahan.
- Musik dan SFX adaptif.
- Animasi pertempuran dan transisi.
- Aksesibilitas: navigasi keyboard penuh, skala teks, mode gerak rendah.

### Fase 4 — Cerita
- [x] Story workshop: nama, lore, naskah, boss.
- [x] Integrasi naskah Bab 1 ke konten.
- [ ] Balancing naratif dan mekanik untuk Bab 1.
- [ ] Canon dan naskah Bab 2+.

### Fase 5 — Distribusi
- Build statis, hosting, PWA opsional.
- Uji kompatibilitas save.
- Playtest dan tuning.

## Prinsip yang dijaga

- Konten tetap terpisah dari mesin.
- Save tetap kompatibel lewat migrasi.
- Pertempuran tetap deterministik dan dapat diuji.
- Setiap konsep ML harus terasa sebagai mekanik, bukan hanya teks.
