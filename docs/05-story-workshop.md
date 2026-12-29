# 05 — Story Workshop

Dokumen ini kosong dengan sengaja. Isinya adalah **slot** untuk menulis cerita bersama setelah kerangka teknis stabil.

## Aturan kolaborasi

- Sistem tidak boleh diubah hanya untuk menampung teks. Teks masuk ke field yang sudah ada.
- Setiap keputusan cerita harus punya konsekuensi mekanik atau minimal flag.
- Nama yang belum final tetap memakai penanda `[nama menyusul]`.

## Template karakter

```
### [id 00]
Nama: Hinel Danka
Peran: mc
Ingin: menaklukan dunia machine learning dan menemukan rahasia tentang bagaimana machine learning bekerja
Takut: kehilangan arah dalam mental
Rahasia: dia memiliki keberanian yang kuat
Suara/gaya bicara: pemberani, leader, ambivert
Hubungan dengan MC:
Hubungan dengan automaton:
Arc: the start of something machine-ry
```

```
### [id 01]
Nama: bob the slayer
Peran: side character
Ingin: membuat kota mc aman
Takut: polisi corrupt
Rahasia: dapat melihat negative frontal
Suara/gaya bicara: extrovert, coldblooded killer
Hubungan dengan MC: teman jauh
Hubungan dengan automaton: gaptek dalam teknologi steam
Arc: the start of something machine-ry
```

## Template bab

```
### Bab [1] — [beep bop]
Topik ML: supervised learning
Pertanyaan yang diajukan: dia menyerang apa
Negative Frontal: syntax
  Wujud: nirmana dengan kaki
  Ketakutan yang diwakili: kesenangan manusia
  Kesalahan ML yang diwakili: optimatisasi gradient
  Cara mengalahkan: dengan menggunakan ATK, mc punya
Hidden technique: mengoleksi data tabular mc
Hidden syntax: 
Perubahan dunia setelahnya: tidak ada
Flag yang diset: side mob
```

## Template boss

```
Nama: shifter
Archetype: clustering
Frasa kunci (maks 3):
Fase 1: mad
Fase 2: abtracts
Dialog kekalahan: aku tak akan selalu mengingatmu wahai manusia
Hadiah: keys of regression
Petunjuk visual: skeleton dan neural network
```

## Konvensi flag

- `story.<bab>.<peristiwa>` untuk progres cerita.
- `world.<nama>` untuk keadaan dunia.
- `boss.<id>.defeated` untuk pencapaian opsional.
- Nilai boleh boolean, angka, atau string.

## Konvensi dialog

- Satu ide per simpul.
- Maksimal ~220 karakter per baris.
- Pilihan harus berbeda secara makna, bukan hanya nada.
- Jangan menulis spoiler di label pilihan.

## Yang perlu diputuskan bersama

- Nama MC dan automaton.
- Arti "HINEL".
highly integrated neural explicit life

- Asal Negative Frontal dan aturan manifestasinya.
berawal dari negative pemkirian manusia terhadap dunia abstract dan matematika, bermanifestasi Ketika manusia sedang burnout

- Apakah cerita linear atau bercabang.
linear

- Nada: melankolis, heroik, surealis, atau horor industrial.
heroik, surealis, dark fantasy steampunk

- Bahasa teknis: seberapa sering istilah English dipertahankan.

---

## Canon Bab 1 (disetujui 2026-10-24)

### Keputusan pemilik

- Arti HINEL: **Highly Integrated Neural Explicit Life**.
- MC: **Hinel Danka**, mekanik muda; ingin menaklukkan dunia ML dan memahami cara kerjanya; takut kehilangan arah dalam mental; berani, leader, ambivert.
- Automaton: **HINEL-0**, ciptaan pertama Hinel Danka, dinamai dari proyek HINEL. Hubungan pencipta–ciptaan yang belajar bersama.
- Bob the Slayer: role schema `npc`; teman jauh; bisa melihat Negative Frontal; gaptek teknologi steam; takut polisi korup.
- Negative Frontal: lahir dari pikiran negatif manusia tentang dunia abstrak dan matematika; bermanifestasi saat burnout.
- Struktur: **linear**.
- Nada: **heroik, surealis, dark fantasy steampunk**.
- Bahasa: narasi Indonesia + istilah ML English (asumsi dari keputusan fase 0).
- Bab 1: **Syntax** (mid-boss) lalu **Shifter** (chapter boss).

### Usulan yang diisi `[usulan]`

| Field | Isi |
|---|---|
| Judul bab | **Beep Bop** (dipertahankan; bekerja sebagai judul ironis) |
| Topik | Supervised learning; pertanyaan MC: "dia menyerang apa?" |
| Syntax — wujud | Nirmana berkaki |
| Syntax — ketakutan | Kesenangan manusia |
| Syntax — kesalahan ML | Optimasi gradient yang lepas kendali |
| Syntax — cara kalah | Serang pola yang belum dioptimalkannya lewat ATK HINEL-0; latih korteks agar validation accuracy naik |
| Syntax — fase | "Fase Hasrat" → "Fase Nirmana" (50%, attack ×1.25) |
| Hidden technique | **Pengumpul Data Tabular** (`validation-bonus 0.06`; ID `tech-analisis`) |
| Hidden syntax | **`split_bersih()`** (regularisasi +0.2; ID `syntax-split-bersih`) |
| Shifter — frasa kunci | "Kau memberi nama pada pola." / "Aku tidak mengingat titik-titikmu." / "Aku hanya mengingat bentuknya." |
| Shifter — fase | "Mad" → "Abstracts" (50%, attack ×1.3) |
| Hadiah Shifter | **`keys_of_regression()`** (`learningRateBonus: -0.3`; ID `syntax-keys-of-regression`) |
| Flag | `story.bab1.intro-seen`, `story.bab1.bob-met`, `story.bab1.side-mob`, `story.bab1.syntax-defeated`, `story.bab1.shifter-defeated`, `story.bab1.complete` |
| Balance | Scrap Hound 70 HP; Syntax 110 HP / ATK 8; Shifter 140 HP / ATK 8; mulai dengan 1 repair kit; Bob dan kedua boss memberi repair kit; Syntax memulihkan 50% HP HINEL-0 |

### Catatan adaptasi

- "MC punya ATK" diartikan sebagai ATK yang dikendalikan MC melalui HINEL-0; MC tidak bertarung langsung.
- "side character" dipetakan ke role `npc` karena `CharacterDef` hanya menerima `mc`, `automaton`, `npc`, atau `boss`.
- "Perubahan dunia setelahnya: tidak ada" dipertahankan; konsekuensi Bab 1 disimpan sebagai flag, bukan perubahan peta.

