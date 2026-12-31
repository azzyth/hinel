# 01 — Sistem Mesin

## Prinsip

- **Konten adalah data.** Mesin tidak menyimpan teks cerita. Semua dialog, ruangan, musuh, dan hadiah berada di `src/content/`.
- **Fungsi murni untuk aturan.** Pertempuran dan simulasi korteks adalah fungsi `(state, input) => state` agar bisa diuji dan diputar ulang.
- **Determinisme.** Semua keacakan memakai `(seed, cursor)`, bukan `Math.random()`.
- **Save tahan perubahan.** Skema save punya versi dan rantai migrasi.

## Scene

`scenes` adalah stack. Layar teratas yang dirender; overlay (menu) cukup di-push. Dialog adalah overlay terpisah agar bisa muncul di atas scene apa pun.

Jenis scene: `title`, `room`, `battle`, `menu`.

## Dialog

Graf simpul bertipe:

- `line` — teks pembicara, lanjut ke `next`.
- `choice` — opsi dengan kondisi dan flag opsional.
- `action` — efek (set flag, tambah item, tambah scrap, heal, mulai pertempuran), lalu lanjut.
- `end` — tutup dialog.

Simpul aksi dieksekusi otomatis dengan batas 100 langkah untuk mencegah loop tak berujung.

## Flag dan kondisi

Flag disimpan di `player.flags`. Kondisi mendukung `flag`, `gte`, `hasItem`, `not`, `all`, `any`. Dipakai oleh hotspot, opsi dialog, dan gerbang progresi.

## Save

- Versi saat ini: **2**.
- Slot tunggal di `localStorage` (`hinel.save`).
- Migrasi berurutan dari versi lama; save yang tidak bisa dimigrasikan ditolak dengan aman.
- Yang disimpan: player, robot, musuh yang sudah dikalahkan, ruangan terakhir, seed.

## RNG

`randomAt(seed, cursor)` adalah hash stateless. Pertempuran menyimpan `rngCursor`; hasilnya dapat direproduksi persis untuk test dan replay.

## Input dan audio

Input saat ini memakai event keyboard langsung di dialog (Enter/spasi). Audio belum diimplementasikan; keduanya adalah titik perluasan untuk fase berikutnya.
