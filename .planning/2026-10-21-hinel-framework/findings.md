# Findings & Decisions — HINEL

Diverifikasi pada 2026-10-21 dengan membaca seluruh `src/`, `scripts/`, `docs/`, dan menjalankan test + build + validator konten.
Semua isi file ini adalah temuan lokal proyek, bukan instruksi eksternal.

> **Update 2026-10-24:** Bab 1 sudah terintegrasi. Beberapa temuan di bawah sudah diselesaikan; lihat bagian **Pembaruan 2026-10-24 — Integrasi Cerita Bab 1** di akhir dokumen.

## Requirements
- HINEL adalah RPG steampunk (React 18 + Vite 5 + TypeScript 5.5 + Zustand 4 + Zod 3 + Vitest 2).
- Tema: MC mengajari automaton **menggeneralisasi**, bukan menghafal. Setiap konsep ML harus terasa sebagai mekanik.
- Fase 0 (kerangka) sudah selesai; cerita/nama/aset sengaja ditunda (`docs/05-story-workshop.md`).
- Konten = data bertipe di `src/content/`; mesin tidak menyimpan teks cerita.
- Determinisme penuh: pertempuran dan dataset harus bisa direplay dari `(seed, cursor)`.
- Save harus tahan perubahan lewat versi + rantai migrasi.

## Research Findings

### Peta direktori (yang benar-benar ada)
```
src/
  App.tsx  main.tsx
  engine/
    flags/evaluate.ts        (+ __tests__/evaluate.test.ts)
    rng/random.ts
    save/save.ts             (+ __tests__/save.test.ts)
  systems/
    battle/battle.ts         (+ __tests__/battle.test.ts)
    cortex/classifier.ts dataset.ts metrics.ts state.ts train.ts (+ __tests__/cortex.test.ts)
    curriculum/curriculum.ts
    economy/shop.ts
    progression/progression.ts
  state/store.ts initial.ts dialogueController.ts
  ui/components/ CortexPanel.tsx DialogueBox.tsx Gauge.tsx NoticeBar.tsx StatusBar.tsx
  ui/screens/    TitleScreen.tsx RoomScreen.tsx BattleScreen.tsx MenuScreen.tsx
  ui/theme/theme.css
  content/       index.ts characters.ts rooms.ts dialogue.ts enemies.ts
                 techniques.ts syntax.ts items.ts curriculum.ts
  data/schemas/content.ts  data/__tests__/content.test.ts
  types/         content.ts game.ts
  shared/        labels.ts math.ts
scripts/validate-content.ts
docs/00-vision.md .. 06-roadmap.md
.planning/2026-10-21-hinel-framework/   ← plan aktif (file ini)
.planning/.active_plan
dist/            (hasil build, di-.gitignore)
```
Tidak ada: `src/engine/{scene,dialogue,input,audio}`, `src/systems/negafront` (diklaim README), `schema` Zod untuk save.

### Kontrak inti

**RNG — `src/engine/rng/random.ts`**
- `randomAt(seed, cursor): number` — hash stateless → [0,1).
- `hashString(value): number` — FNV-1a.
- Satu-satunya sumber keacakan. `Math.random()` tidak ada di `src/`.
- Seed acak hanya dibuat sekali saat new game: `freshSeed() = Date.now() % 2147483647` di `src/state/store.ts`. Seed ikut disimpan, jadi save/load tetap reproducible.

**Battle — `src/systems/battle/battle.ts`**
```ts
startBattle(state, enemyId): GameState
createBattle(enemy: EnemyDef, seed): BattleRuntime
applyBattleAction(state, action: BattleAction): GameState   // 'attack'|'defend'|'train'|'analyze'|'item'
finishBattle(state): GameState
TRAIN_COMPUTE_COST = 2; ANALYZE_COMPUTE_COST = 1
```
- `BattleRuntime = { enemyId, round, enemyHp, enemyPhaseIndex, phase: 'player'|'victory'|'defeat', defending, seenVariants, unseenVariants, log, seed, rngCursor, rewardsGranted }`.
- Seed battle: `(state.seed ^ hashString(enemyId)) >>> 0`. Satu draw RNG per serangan (`rngCursor++`).
- Varian: `seenCount = ceil(variantCount/2)`; varian `< seenCount` memakai `trainAccuracy`, sisanya `validationAccuracy`.
- Damage aktual:
  ```
  accuracy = clamp((untrained ? 0.35 : seen ? trainAccuracy : validationAccuracy)
                   + techniqueBonus('validation-bonus'), 0.05, 0.99)
  power    = frame.power + techniqueBonus('damage-bonus')
  damage   = max(1, round((power - enemy.defense * 0.4) * (0.55 + accuracy)))
  ```
- Hadiah diberikan sekali via `rewardsGranted`; `advancePhase` memakai `atHpPercent` menurun.
- Catatan: `applyBattleAction` shallow-clone lalu memutasi nested `battle`/`player`/`robot` (copy-on-write hanya di level atas). Aman untuk Zustand, bukan immutable dalam.

**Cortex — `src/systems/cortex/*`**
```ts
trainCortex(cortex, datasetKey, seed, modifiers = {}): CortexState
memorizationFor(epochs, config, datasetSize, regularizationBonus = 0): number
generateDataset(seed, key, size = 80): Dataset      // 70/30, noise 14% hanya di train
computeCortexMetrics(dataset, classifier, memorization): CortexMetrics
classifyStatus(epochsTrained, metrics): CortexStatus
class PrototypeClassifier implements Classifier { fit(samples); predict(features, memorization) }
```
- `memorization = clamp(epochs*learningRate / max(n_train,1), 0, 1) * (1 - clamp(regularization + bonus, 0, 0.9))`.
- `epochsPerTrain = 8`.
- Dataset key: `enemy.id` saat battle, `'training-sim'` saat latihan di workshop.
- Status: `untrained` (epoch 0), `underfit` (train & val < 70%), `overfit` (gap ≥ 10 poin), selain itu `balanced`.
- `CortexState` tidak pernah dimutasi in-place.

**State — `src/types/game.ts`**
```
{ player: { scrap, insight, xp, level, inventory, flags },
  robot:  { name, frame:{maxHp,armor,speed,power,maxCompute}, hp, compute,
            cortex: CortexState, equippedSyntax[], unlockedTechniques[] },
  scenes: Scene[],            // stack, elemen terakhir dirender
  dialogue: { graphId, nodeId } | null,   // overlay, bukan Scene
  battle: BattleRuntime | null,
  defeatedEnemyIds, seed, lastSavedAt }
```
Store (`src/state/store.ts`) menambah `notice` dan action: newGame, loadGame, saveGame, goToTitle, resetGame, openRoom, openMenu, closeScene, interactHotspot, startDialogue, advanceDialogue, chooseDialogueOption, startBattle, battleAction, finishBattle, trainRobot, useItem, buyItem, setNotice, clearNotice.

**Save — `src/engine/save/save.ts`**
- `SAVE_VERSION = 2`, `SAVE_KEY = 'hinel.save'` (slot tunggal, localStorage, dijaga untuk SSR).
- `SaveData = { version, savedAt, player, robot, defeatedEnemyIds, roomId, seed }`.
- `roomId` = scene terakhir yang punya `roomId`, default `'workshop-hub'`.
- Migrasi hanya `1 → 2` (menambah `player.insight ?? 0`); loop dengan guard > 10; versi tak dikenal/terlalu baru ditolak.
- Tidak ada validasi Zod untuk `SaveData` — hanya guard struktural.

**Dialog — `src/state/dialogueController.ts`**
- `startDialogue`, `advanceDialogue`, `chooseDialogueOption`.
- Aksi (`set-flag`, `add-item`, `add-scrap`, `heal`, `start-battle`, dst.) dieksekusi otomatis dengan batas **100 langkah** (`resolveNode`).
- Kondisi: `flag`, `gte`, `hasItem`, `not`, `all`, `any` (`src/engine/flags/evaluate.ts`; kind tak dikenal → `false`).

### Validasi konten
1. Zod: `src/data/schemas/content.ts` — character, room/hotspot, dialogue (recursive condition), enemy/bossPhase/rewards, technique, syntax, item, curriculum.
2. `validateContent(): string[]` di `src/content/index.ts`:
   - `safeParse` tiap entri + cek ID duplikat untuk 7 koleksi;
   - lint referensi: target hotspot (dialog/room/enemy), node `start`, speaker `line`, `next` opsi, aksi `add-item`/`start-battle`, hadiah musuh (`techniqueId`/`syntaxId`/`itemId`/`defeatDialogueId`);
   - invariant `enemy.phases[0].atHpPercent === 1`.
3. Wiring: `src/main.tsx` hanya saat `import.meta.env.DEV` → `console.error` (tidak memblokir render); `npm run validate-content` → `tsx scripts/validate-content.ts` (exit 1 bila gagal); test `src/data/__tests__/content.test.ts` menuntut hasil `[]`.

### Test yang ada (baseline 2026-10-21: 5 file, 19 test, semua lulus)
| File | Cakupan |
|---|---|
| `src/systems/cortex/__tests__/cortex.test.ts` (8) | determinisme dataset, split 70/30, noise di train, confusion-based metrics, 4 status, memorization memperlebar gap, epoch++, regularization mengecilkan gap |
| `src/systems/battle/__tests__/battle.test.ts` (4) | replay deterministik, damage, hadiah sekali, compute tidak cukup tidak memajukan ronde |
| `src/engine/save/__tests__/save.test.ts` (3) | migrasi 1→2, penolakan versi tak dikenal/null, `toSaveData` mencatat room terakhir |
| `src/engine/flags/__tests__/evaluate.test.ts` (3) | semua jenis kondisi |
| `src/data/__tests__/content.test.ts` (1) | konten bawaan valid |

Tidak tercakup: `state/store.ts`, `state/dialogueController.ts`, `progression`, `economy`, `curriculum`, seluruh UI, `scripts/validate-content.ts`. Vitest `environment: 'node'` dan `include: ['src/**/*.test.ts']` — test `.tsx` tidak akan dijalankan.

### Gap nyata dan dead code (urut prioritas)
1. **Toko tidak bisa diakses.** `SHOP_STOCK`, `buyItem` (system + store) ada, tapi hotspot `shop` hanya set notice "Toko belum dibuka pada fase kerangka."; tidak ada UI yang memanggil `buyItem`. Akibatnya `item-compute-cell` tidak pernah bisa masuk inventory.
2. **Hadiah tak terjangkau.** `syntax-early-stop` dan `tech-kalibrasi` terdefinisi tetapi tidak diberikan musuh mana pun.
3. **`getCurriculumSlot` tidak pernah dipanggil**; `RoomScreen.tsx` menduplikasi logika clamp secara inline → dua sumber kebenaran.
4. **`unlockEnemyRewards` langsung memasukkan syntax ke `equippedSyntax`** (auto-equip); tidak ada daftar `unlockedSyntax` maupun UI equip.
5. **`frame.speed` dideklarasikan tetapi tidak pernah dibaca/dirender.**
6. **`BattleScreen` hanya menampilkan 2 item pertama** (`itemEntries.slice(0, 2)`).
7. **Validasi konten belum menegakkan:** reachability simpul `end`, ID hotspot duplikat dalam satu room, pemetaan `curriculum.bossArchetype` → musuh nyata, konten orphan, dan skema save.
8. **Config mati:** alias `@/*` ada di `tsconfig.json` + `vite.config.ts` tetapi tidak dipakai (semua import relatif).

### Dokumentasi vs kode
| Dokumen | Klaim | Kenyataan |
|---|---|---|
| `README.md` | `src/engine/` berisi scene, dialog, input, audio | Tidak ada folder itu; scene stack di `state/store.ts`, dialog di `state/dialogueController.ts`, input = `keydown` di `DialogueBox.tsx`, audio belum ada |
| `README.md` | `src/systems/negafront` | Tidak ada; "negafront" hanya nilai `EnemyDef.kind` |
| `docs/03-battle.md` | formula damage `(power + bonus − defense×0.4) × (0.55 + accuracy)` | Kode memakai `power = frame.power + damage-bonus` (bukan `+bonus` generik) dan `accuracy` di-clamp 0.05–0.99 plus bonus teknik `validation-bonus` |
| `docs/04-content-pipeline.md` | setiap dialog wajib punya simpul `end` tercapai | Tidak divalidasi |
| `docs/04-content-pipeline.md` | `learningRateBonus` didokumentasikan | `syntax-early-stop` ada tetapi tak terjangkau |
| `docs/06-roadmap.md` | Fase 1 berisi syntax aktif, pohon teknik, classifier alternatif, decision boundary | Belum ada satu pun |

### Penanda `TODO(story)` (update 2026-10-24)
Bab 1 sudah memakai canon. Di `src/` hanya tersisa komentar template di `types/content.ts`; tidak ada teks naratif placeholder di Bab 1. Bab 2+ belum ditulis dan akan memakai penanda yang sama.

### Kondisi lingkungan
- **Bukan repository git.** `git status` → "not a git repository". Jangan mengandalkan `git diff`, checkpoint, atau commit; verifikasi lewat test/build.
- Windows, PowerShell 5.1. Package manager: npm (`package-lock.json`).
- `.gitignore` saat ini: `node_modules`, `dist`, `coverage`, `*.local`, `.DS_Store`.
- `.commandcode/taste/taste.md` berisi preferensi pemilik (bahasa Indonesia kasual, minta plan dulu).
- Baseline: `npm test` 19/19 lulus; `npm run build` lulus (89 modul, `dist/assets/index-*.js` 238.83 kB); `npm run validate-content` → "Konten valid: skema dan referensi silang lolos."

## Technical Decisions
| Decision | Rationale |
|----------|-----------|
| Plan aktif = `.planning/2026-10-21-hinel-framework` | Named plan bisa di-pin (`PLAN_ID`/`PWF_PLAN_ROOT`) untuk sesi paralel |
| Dokumen belum diubah pada sesi penyiapan ini | Perubahan isi dimasukkan ke Phase 2 agar terpisah dari penyiapan memori proyek |
| Urutan Fase 1 belum ditetapkan | Dua kandidat (syntax aktif vs classifier alternatif) sama-sama ada di roadmap; menunggu pilihan pemilik |
| Baseline diverifikasi tanpa git | Repo belum diinisialisasi; test/build/validator adalah sumber kebenaran |

## Issues Encountered
| Issue | Resolution |
|---|---|
| `git status` gagal (bukan repo) | Tidak diinisialisasi; jangan pakai operasi git |
| Command gabungan build+validate exit 255 | Bukan kegagalan build; stderr npm dibungkus `RemoteException` PowerShell 5.1. Jalankan perintah terpisah |
| Output PowerShell berisi CLIXML | Artefak `-NonInteractive`; abaikan |

## Resources
- `README.md`, `docs/00-vision.md` … `docs/06-roadmap.md`
- `src/types/game.ts`, `src/types/content.ts` — sumber kebenaran bentuk data
- `src/systems/cortex/*`, `src/systems/battle/battle.ts` — aturan inti
- `scripts/validate-content.ts` + `src/content/index.ts` — validasi konten
- Skill: `planning-with-files` (`C:\Users\PONGO AMD\.commandcode\skills\planning-with-files`)

---

## Pembaruan 2026-10-24 — Integrasi Cerita Bab 1 "Beep Bop"

### Story canon
- HINEL = **Highly Integrated Neural Explicit Life**.
- MC: **Hinel Danka** — pemberani, leader, ambivert; ingin menaklukkan dunia ML; takut kehilangan arah dalam mental.
- Automaton: **HINEL-0** — ciptaan pertama Hinel Danka, dinamai dari proyek HINEL.
- Bob the Slayer — role `npc`; teman jauh; bisa melihat Negative Frontal; gaptek teknologi steam; takut polisi korup.
- Negative Frontal — lahir dari pikiran negatif tentang dunia abstrak dan matematika; muncul saat burnout.
- Cerita linear; nada heroik, surealis, dark fantasy steampunk.
- Bab 1: **Syntax** (mid-boss, supervised learning/optimasi gradient) → **Shifter** (chapter boss, clustering).
- Bahasa: narasi Indonesia + istilah ML English.

### Story integration map
| Field workshop | Implementasi | Mekanik |
|---|---|---|
| Hinel Danka | `characters.ts` id `mc` | speaker dialog |
| HINEL-0 | `characters.ts` id `automaton`; `createInitialRobot().name` | nama robot di UI/battle |
| Bob the Slayer | `characters.ts` id `bob-the-slayer`; hotspot `city-district/bob` | dialog + repair kit |
| Syntax | `enemies.ts` `nf-syntax`; hotspot `mind-dungeon/syntax` | fase Hasrat/Nirmana; reward teknik + syntax |
| Shifter | `enemies.ts` `nf-shifter`; hotspot `mind-dungeon/shifter` | fase Mad/Abstracts; reward keys_of_regression |
| Hidden technique | `techniques.ts` `tech-analisis` → Pengumpul Data Tabular | `validation-bonus 0.06` |
| Hidden syntax | `syntax.ts` `syntax-split-bersih`, `syntax-keys-of-regression` | regularisasi +0.2; learning rate −0.3 |
| Flag "side mob" | `enemies.ts` scrap-hound `rewardFlag` | `story.bab1.side-mob` |
| Judul bab | `curriculum.ts` "Bab 1 — Beep Bop" | caption ruangan |
| Nama robot | `src/systems/cortex/state.ts` | `HINEL-0` |

### Perubahan kode
- `EnemyRewards.rewardFlag?: { key, value }` + schema Zod + aplikasi di `resolveVictory`.
- `getCurriculumSlot(level, flags)` sadar flag; `RoomScreen` memakai helper.
- `createInitialState` mulai dengan 1 `item-repair-kit`.
- `newGame` auto-membuka `intro-bab1`.
- `BattleScreen` menampilkan semua item.
- `syntax-defeat` memberi repair kit + `heal-robot` 50% HP.
- Validator: reachability `end`, orphan, hotspot ID duplikat.
- 8 dialog Bab 1 menggantikan seluruh stub.

### Gap yang diselesaikan
1. README tidak lagi mengklaim `engine/{scene,dialogue,input,audio}` atau `systems/negafront`.
2. `docs/03-battle.md` sudah memuat clamp + bonus teknik + `rewardFlag`.
3. `docs/04-content-pipeline.md` menyatakan validator menegakkan reachability/orphan/hotspot.
4. `getCurriculumSlot` tidak lagi mati; `RoomScreen` tidak menduplikasi clamp.
5. `syntax-keys-of-regression` reachable dari `nf-shifter`.
6. `scrap-hound`, `nf-syntax`, `nf-shifter` memberi flag cerita yang dipakai kondisi hotspot.
7. `docs/07-art-prompts.md` diselaraskan ke HINEL-0, `nf-syntax`, `nf-shifter`.

### Gap yang tersisa
1. Toko masih belum dapat diakses; `SHOP_STOCK`/`buyItem` belum punya UI.
2. `syntax-early-stop` dan `tech-kalibrasi` tetap reserved/tidak terjangkau.
3. `frame.speed` masih tidak dibaca.
4. Belum ada skema Zod untuk `SaveData`.
5. Clustering Shifter belum punya mekanik khusus; masih memakai varian/fase.
6. Balance Bab 1 baru diverifikasi lewat smoke otomatis, belum playtest manusia.
7. Save lama dengan `robot.name = 'UNIT-0'` tetap memuat nama lama (kosmetik); new game memakai HINEL-0.

### Baseline baru (2026-10-24)
| Test | Actual | Status |
|---|---|---|
| `npm test` | 5 file / 19 test lulus | pass |
| `npm run build` | 90 modul, bundle JS sekitar 245.9 kB | pass |
| `npm run validate-content` | "Konten valid" | pass |
| `npm run lint` | bersih | pass |
| Smoke Bab 1 (Chrome CDP) | 21/21 cek lulus, 0 exception, 0 console error | pass |

### Lingkungan
- Masih bukan repository git; verifikasi lewat test/build/validator/smoke.
- `NODE_ENV=production` di shell membuat `npm install` melewati devDependencies → gunakan `npm install --include=dev`.
- Sesi paralel membuat `docs/07-art-prompts.md`; sudah dipertahankan dan diselaraskan dengan canon.

---

## Art integration 2026-10-24 — Karakter 8-bit di game

### Sumber & output
- Sumber: `docs/8bits visual/characters/` — 3 sheet 1312×1199; file asli tidak diubah.
- Script: `scripts/extract-character-art.ps1` (Windows `System.Drawing`, `NearestNeighbor`).
- Crop potret: **X=30, Y=75, W=478, H=478**.
- Output:
  - `public/assets/characters/<slug>-portrait.png` (256×256)
  - `public/assets/characters/<slug>-portrait-32.png` (32×32)
  - `public/assets/character-sheets/<slug>.png` (salinan sheet)
- Slug: `hinel-danka`, `hinel-0`, `bob-the-slayer`.
- Regenerasi: `npm run extract-art`.

### Kode & UI
- `src/content/art.ts`: `CharacterArt`, `CHARACTER_ART`, `characterArtById`, `portraitFor`, `CORE_PALETTE`.
- `DialogueBox`: potret speaker untuk node `line`; potret MC untuk `choice`; fallback `◈`/`?` untuk boss/NPC tanpa sheet.
- `TitleScreen`: hero portrait Hinel 220px.
- `GalleryScreen` + `Scene.kind = 'gallery'` + `openGallery()` + tombol Menu + lightbox.
- CSS: `.dialogue-body`, `.dialogue-portrait`, `.title-hero`, `.title-portrait`, `.gallery-*`, `.lightbox*`, responsif.
- Docs: `docs/07` bagian aset final, `docs/06` presentasi, `README`.

### Baseline baru (2026-10-24)
| Test | Actual | Status |
|---|---|---|
| `npm run extract-art` | 3 karakter, 6 potret, 3 sheet | pass |
| `npm test` | 5 file / 19 test lulus | pass |
| `npm run build` | 92 modul, CSS 15.69 kB, JS 250.28 kB | pass |
| `npm run validate-content` | "Konten valid" | pass |
| `npm run lint` | bersih | pass |
| Smoke art (Chrome CDP) | 11/11 cek lulus, 0 exception, 0 console error | pass |
| Smoke Bab 1 (regresi) | 21/21 cek lulus, 0 exception, 0 console error | pass |

### Catatan
- Crop pertama sudah pas; tidak perlu kalibrasi ulang.
- Boss belum punya potret; dialog memakai placeholder simbol.
- Full sheet total ~1.7 MB; galeri memakai eager/lazy preview + lightbox.
- `NODE_ENV=production` tetap berlaku untuk instalasi dev.

---

## Sprite integration 2026-10-24 — Walk cycle 4 arah

### Sumber & output
- Sumber: grid "SPRITE BERGERAK" di tiga sheet `docs/8bits visual/characters/` (tidak diubah).
- Grid: 4 kolom frame × 4 baris arah (ATAS, BAWAH, KIRI, KANAN).
- Sel: **100×135 px**; crop kolom `155/260/365/470`, baris `635/770/905/1040`.
- Latar panel dihapus dengan flood fill tolerance 24; baris border bawah dibersihkan.
- Output: `public/assets/sprites/<slug>-sprite-sheet.png` (400×540, transparan).
- Slug: `hinel-danka`, `hinel-0`, `bob-the-slayer`.
- Regenerasi: `npm run extract-sprites` → `scripts/extract-character-sprites.ps1`.

### Kode & UI
- `src/content/sprites.ts`: `SPRITE_ART`, `spriteArtById`, `DIRECTION_ROW`.
- `src/ui/components/CharacterSprite.tsx`: 4 frame @140 ms, `direction`, `scale`, `playing`; menghormati `prefers-reduced-motion`.
- `GalleryScreen`: showcase Hinel di atas HINEL-0 + `CharacterSprite` kecil di setiap kartu.
- `RoomScreen`: sprite Bob dekoratif di `city-district`, interaksi tetap lewat hotspot.
- CSS: `.character-sprite`, `.sprite-showcase`, `.sprite-stage`, `.sprite-figure`, `.gallery-sprite-row`, `.room-sprite*`.
- Docs: `docs/07` bagian sprite, `docs/06` presentasi, `README`.

### Baseline baru (2026-10-24)
| Test | Actual | Status |
|---|---|---|
| `npm run extract-sprites` | 3 sheet 400×540 transparan | pass |
| `npm test` | 5 file / 19 test lulus | pass |
| `npm run build` | 94 modul, CSS 17.34 kB, JS 252.65 kB | pass |
| `npm run validate-content` | "Konten valid" | pass |
| `npm run lint` | bersih | pass |
| Smoke art (Chrome CDP) | 17/17 cek lulus, 0 exception, 0 console error | pass |
| Smoke Bab 1 (regresi) | 21/21 cek lulus, 0 exception, 0 console error | pass |

### Catatan
- Label sheet "24×24" tidak dipakai literal; frame 100×135 dipilih agar proporsi tidak gepeng.
- Arah selain BAWAH sudah tersedia di sheet, siap dipakai untuk kontrol arah nanti.
- Sprite Bob di Distrik adalah dekorasi; collision/gerak bebas belum ada.
- `NODE_ENV=production` tetap berlaku untuk instalasi dev.
