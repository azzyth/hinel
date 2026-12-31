# 07 — Art Prompts (8-bit)

Dokumen ini berisi **prompt generasi gambar 8-bit** untuk aset visual HINEL: karakter, latar, dan atribut item.
Sumber referensi: canon Bab 1 di `../02-cerita/05-story-workshop.md` dan konten nyata di `src/content/`.
Sejak 2026-10-24, Bab 1 sudah terintegrasi: Hinel Danka, HINEL-0, Syntax, dan Shifter adalah nama canon.

Penggunaan: salin blok prompt apa adanya ke generator gambar (Midjourney / DALL-E / Stable Diffusion / dll).
Setiap prompt **wajib diawali Global Style Block** agar aset/visual satu keluarga.

---

## 0. Global Style Block

Prefix yang dipakai di SEMUA prompt:

```
8-bit pixel art, limited 16-color palette, dark fantasy steampunk world,
brass and copper machinery, steam pipes and gears, gritty but heroic mood,
surrealist undertones, crisp pixel edges, no anti-aliasing, no dithering blur,
(old-school NES/Sega JRPG visual language)
```

### Palet inti (hex)

| Peran | Hex |
|---|---|
| Brass highlight / kuning emas | `#FFD24A`, `#C9A227`, `#8C6A1E` |
| Copper / besi tua | `#B0623A`, `#7A4A2E` |
| Dark iron & bayangan | `#2B2119`, `#4A3B2E` |
| Steam & kertas | `#E8E2D0`, `#9AA0A6` |
| Aksen korteks / komputasi (teal) | `#3FBF9F` |
| Realm mental / Negative Frontal (ungu-magenta) | `#7A2E8E`, `#4B1E5C`, `#12081F` |
| Aksen bahaya (merah) | `#B03A2E` |

### Ukuran sprite yang disarankan

| Aset | Ukuran |
|---|---|
| Portrait karakter | 32×32 (upscale ×4 tanpa smoothing) |
| Sprite karakter bergerak | 24×24 |
| Sprite boss / Negative Frontal | 48×48 |
| Background ruangan | 256×224 (rasio layar NES) |
| Ikon item | 16×16 |

Skema ID mengikuti konvensi konten: kebab-case, stabil, jangan diubah setelah dipakai save.

---

## 1. Karakter

### 1.1 Hinel Danka (MC) — `mc`

> Peran: mc — pemberani, leader, ambivert. Ingin menaklukkan dunia machine learning. Takut kehilangan arah dalam mental.

**Portrait (32×32):**

```
[Global Style Block], character portrait of a young brave leader named Hinel,
dark messy hair under brass steampunk goggles pushed up on the forehead,
high-collared dark leather coat with hand-stitched chalk equation patterns,
holding a battered notebook full of scrawled machine learning diagrams,
confident forward-leaning pose, warm lantern light from the side,
determined eyes with a faint flicker of doubt deep inside,
16 colors max, 32x32 sprite, centered, plain dark-iron background
```

**Sprite bergerak (24×24, 4 arah):**

```
[Global Style Block], 24x24 walking sprite of Hinel,
young leader in dark leather coat with brass goggles on forehead,
notebook strapped to the belt, small lantern clipped at the hip,
4-direction walk cycle, clean readable silhouette in 16-color palette
```

### 1.2 Bob the Slayer — `bob-the-slayer`

> Peran: side character — extrovert, "coldblooded killer", teman jauh MC, gaptek teknologi steam.
> Rahasia: dapat melihat Negative Frontal. Takut: polisi corrupt.

**Portrait (32×32):**

```
[Global Style Block], character portrait of Bob the Slayer,
lanky dangerous man with a wide fearless grin, hooded traveler cloak
stitched together from scrap fabric, one normal eye and one glowing violet eye
(the glowing eye sees invisible extra-dimensional manifestations),
wields a chipped machete reforged from scrap metal and a broken gear-barrel pistol
that clearly does not work (tech-illiterate, gears assembled backwards),
smoke curling behind him, alley corner of a steampunk city at night,
corrupt police lanterns glowing red far in the background,
16 colors max, 32x32 sprite
```

**Sprite bergerak (24×24):**

```
[Global Style Block], 24x24 walking sprite of Bob the Slayer,
hooded cloak, mismatched glowing violet eye visible under the hood,
scrap machete at hand, restless confident stride,
4-direction walk cycle, 16-color palette
```

### 1.3 HINEL-0 (Automaton) — `automaton`

> Automaton adalah cermin pemahaman MC; MC tidak bertarung langsung.

**Portrait + sprite (24×24):**

```
[Global Style Block], 24x24 sprite and portrait of HINEL-0,
small friendly-looking steampunk automaton,
boiler-plated chest with a glowing teal pressure gauge as its heart,
tube arms with exposed patch cables plugging into labeled sockets,
a card-slot on the forehead where data cards are inserted,
one round glass eye that changes expression,
patches of mismatched metal showing it is built from workshop scraps,
steam puffing softly from shoulder vents, teal glow accents,
readable silhouette, 16-color palette
```

### 1.4 Negative Frontal: Syntax — `nf-syntax`

> Lahir dari pikiran negatif manusia terhadap dunia abstrak dan matematika, bermanifestasi saat manusia burnout.
> Wujud: nirmana dengan kaki. Ketakutan yang diwakili: kesenangan manusia.

**Sprite musuh (48×48):**

```
[Global Style Block], 48x48 enemy sprite of a Negative Frontal manifestation,
a surreal floating NIRMANA abstract entity with two long thin stick legs,
its body is a cracked porcelain smiling mask (the smile is too joyful,
representing human pleasure), pale grinning face,
edges of its body dissolve into floating handwritten numbers,
around it orbit identical copies of the exact same small object,
repeating over and over (memorizing the same data),
hairline cracks across its surface (brittle against anything new),
dark purple-magenta aura bleeding into reality, copper chains drifting nearby,
16-color palette, dark void background
```

**Sprite boss Syntax (48×48)** — untuk `nf-syntax`, dua fase:

```
[Global Style Block], 48x48 boss sprite of Syntax, the Negative Frontal of runaway optimization,
phase 1 "Fase Hasrat": proud cracked porcelain mask, surrounded by
a dense ring of identical memorized objects and tangled chalk equations,
its legs twitching toward a glowing human-pleasure lantern it can never reach,
phase 2 "Fase Nirmana": same body swelling larger, mask hairline cracks widening,
the mask dissolving into an abstract nirmana shape while the legs keep walking
with no direction, memorized objects falling away and shattering into static pixels,
purple-magenta aura, teal validation shards floating just out of its reach,
16-color palette, dark void background
```

### 1.5 Boss Shifter — `nf-shifter`

> Archetype: clustering. Petunjuk visual: skeleton dan neural network. Hadiah: keys of regression.
> Fase 1: Mad. Fase 2: Abstracts. Dialog kekalahan: "Aku tak akan selalu mengingatmu, wahai manusia."

**Sprite boss (48×48, 2 fase):**

```
[Global Style Block], 48x48 boss sprite of the Shifter,
phase 1 "mad": a towering skeletal boss whose bones are glowing neural-network nodes
connected by brass synapse wires, furious posture, one broken hub-eye blazing in its ribcage,
phase 2 "abstract": the skeleton dissolves and reassembles into 3 loose floating clusters
of bone-nodes and wire edges that orbit a central scattered weight,
no clear silhouette anymore, deep purple void with teal cluster lights,
16-color palette, dark void background
```

---

## 2. Latar Belakang (Background)

### 2.1 Bengkel HINEL — `workshop` (Room: `workshop-hub`)

> Hub kerja Hinel Danka dan HINEL-0.

```
[Global Style Block], 256x224 room background of a steampunk inventor's workshop,
brass work bench cluttered with sketches and chalk-drawn ML diagrams,
a chalkboard-curriculum pinned to the wall with a branching topic map,
small automaton assembling station with spare boiler plates and scrap gears,
hanging copper tools, a warm oil lamp glow, steam pipes along the ceiling,
cozy but restless mood, door on the right leading out to the city,
no characters, no text, 16-color palette, side-on JRPG room view
```

### 2.2 Distrik Kuningan — `district` (Room: `city-district`)

> Tempat warga hidup bersama manifestation mereka.

```
[Global Style Block], 256x224 background of a steampunk city street at dusk,
narrow brass-and-brick buildings, gas lamps with warm yellow halos,
smokestacks exhaling slow steam, hanging laundry and cog-signboards,
subtle surreal detail: several townsfolk stand quietly looking ahead while
faint translucent purple figure-shapes hover beside each of them
(invisible mental manifestations), street entrance to a cellar stairway on the right,
heroic melancholic mood, no readable text, 16-color palette, side-on JRPG street view
```

### 2.3 Ruang Mental — `dungeon` (Room: `mind-dungeon`)

> Ruang mental: musuh di sini adalah manifestation, bukan makhluk fisik.

```
[Global Style Block], 256x224 background of a surreal inner mind dungeon,
a void of deep purple and ink-black inverted space,
floating platforms of chalk-drawn equations and half-remembered numbers,
thin brass chains from nowhere anchoring nothing, drifting tear-like light shards,
a hairline crack of violet glow splitting the space (where manifestations leak out),
silent oppressive yet heroic atmosphere, no characters, no readable text,
16-color palette, side-on JRPG dungeon view
```

---

## 3. Atribut Item

Ikon item (16×16) + atribut sesuai `src/content/items.ts`.

Prompts:

```
[Global Style Block], 16x16 item icon of a Repair Kit,
small brass latch-box, tiny wrench and oil can crossed on top,
warm yellow highlight glint
```

```
[Global Style Block], 16x16 item icon of a Compute Cell,
small glass vacuum-tube battery with glowing teal electrode inside,
copper cap and tiny pressure dial
```

```
[Global Style Block], 16x16 item icon of the Keys of Regression,
ornate solar-brass skeleton key, its teeth shaped as a descending curved line,
faint violet aura, small gear ornament at the handle
```

```
[Global Style Block], 16x16 currency icon of Scrap,
jagged shard of copper-plated broken gear, dented, dull glint
```

```
[Global Style Block], 16x16 currency icon of Insight,
tiny floating teal thought-lantern, soft glow, drifting pixel sparks
```

### Tabel atribut

| ID | Nama | Tipe | Deskripsi | Efek (state game) | Harga / Sumber |
|---|---|---|---|---|---|
| `item-repair-kit` | Perangkat Perbaikan | consumable | Memulihkan HP automaton. | `heal` +25 HP | harga 15 scrap; hadiah `scrap-hound` |
| `item-compute-cell` | Sel Komputasi | consumable | Memulihkan compute untuk satu pertempuran. | `compute` +3 | harga 12 scrap |
| `syntax-keys-of-regression` | `keys_of_regression()` | hidden syntax | Kunci regresi dari Shifter; mengunci laju belajar korteks. | `learningRateBonus: -0.3`; flag `story.bab1.shifter-defeated` | hadiah boss `nf-shifter` |
| `scrap` | Scrap | currency | Mata uang bengkel. Beli perangkat & sel komputasi. | — | drop musuh |
| `insight` | Insight | currency | Mata uang pemahaman. Beli teknik di pohon teknik. | — | drop boss / belajar |

---

## Yang perlu diputuskan bersama (menyusul)

- Interpretasi visual fase Shifter per lokasi boss di dunia.
- Palet warna per distrik (kuning umum distrik Kuningan vs realm mental ungu).
- Apakah `keys_of_regression()` butuh ikon item terpisah atau cukup ikon syntax di layar Korteks.

---

## Aset final & ekstraksi (2026-10-24)

Sumber karakter: `docs/8bits visual/characters/`. Tiga sheet berukuran 1312×1199; file asli tidak diubah.

| Karakter | Sheet runtime | Potret 256 | Potret 32 |
|---|---|---|---|
| Hinel Danka | `public/assets/character-sheets/hinel-danka.png` | `public/assets/characters/hinel-danka-portrait.png` | `...-portrait-32.png` |
| HINEL-0 | `public/assets/character-sheets/hinel-0.png` | `public/assets/characters/hinel-0-portrait.png` | `...-portrait-32.png` |
| Bob the Slayer | `public/assets/character-sheets/bob-the-slayer.png` | `public/assets/characters/bob-the-slayer-portrait.png` | `...-portrait-32.png` |

- Crop potret: **X=30, Y=75, W=478, H=478** dari area dalam frame.
- Resize memakai `NearestNeighbor` agar tepi pixel tetap tajam.
- Regenerasi: `npm run extract-art` → `scripts/extract-character-art.ps1` (Windows `System.Drawing`).
- Pemakaian: potret speaker di dialog, hero layar judul, dan galeri karakter + lightbox.
- Boss belum punya sheet; dialog boss memakai placeholder simbol, bukan potret.

### Sprite bergerak (4 arah)

- Grid: 4 kolom frame × 4 baris arah (ATAS, BAWAH, KIRI, KANAN).
- Sel: 100×135 px; sumber crop kolom `155/260/365/470`, baris `635/770/905/1040`.
- Latar panel dihapus dengan flood fill (tolerance 24) + pembersihan baris border.
- Output: `public/assets/sprites/<slug>-sprite-sheet.png` (400×540, transparan).
- Regenerasi: `npm run extract-sprites`.
- Animasi game: 4 frame, 140 ms/frame, default menghadap BAWAH.
- Pemakaian: showcase Hinel di atas HINEL-0 di Galeri; sprite Bob di Distrik; sprite kecil di setiap kartu galeri.
- Catatan: label sheet "24×24" tidak dipakai literal; frame aktual 100×135 agar proporsi karakter tidak gepeng.
