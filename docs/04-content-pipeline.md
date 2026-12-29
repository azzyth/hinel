# 04 — Pipeline Konten

## Alur

```
tulis konten → typecheck → validate-content → test → build
```

## Berkas konten

| Berkas | Isi |
|---|---|
| `characters.ts` | MC, automaton, NPC, boss |
| `rooms.ts` | ruangan + hotspot |
| `dialogue.ts` | graf dialog |
| `enemies.ts` | musuh biasa dan Negative Frontal |
| `techniques.ts` | hadiah teknik pasif |
| `syntax.ts` | hidden syntax yang mengubah cara belajar |
| `items.ts` | item dan harga |
| `curriculum.ts` | peta topik ML struktural |

## Aturan penulisan

1. **Jangan menaruh teks cerita di luar `src/content/`.**
2. Bab 1 sudah memakai canon. Konten bab yang belum ditulis tetap diawali `// TODO(story):`.
3. ID memakai kebab-case dan stabil. Jangan mengganti atau menghapus ID yang mungkin tersimpan di save.
4. Setiap dialog harus punya simpul `end` yang dapat dicapai dan tidak boleh punya simpul orphan.
5. Fase pertama setiap musuh harus `atHpPercent: 1`.
6. Hotspot dalam satu ruangan tidak boleh memakai ID ganda.

## Validasi

`validateContent()` melakukan tiga hal:

- **Skema Zod** — bentuk dan tipe setiap entri.
- **Lint referensi silang** — target ruangan, dialog, musuh, item, speaker, hadiah, dan ID ganda.
- **Lint graf** — setiap dialog harus mencapai minimal satu `end`, semua simpul harus terjangkau, dan hotspot per ruangan harus unik.

Dijalankan otomatis saat boot dev, lewat `npm run validate-content`, dan di unit test.

## Menambah boss baru

1. Tambah entri di `enemies.ts`. Isi `archetype` dengan konsep ML-nya.
2. Tentukan fase dan ambang HP.
3. Tentukan hadiah: `techniqueId`, `syntaxId`, `itemId`, `rewardFlag`, atau kombinasinya.
4. Tambah ruangan/hotspot yang memulai pertempuran.
5. Tambah cabang kurikulum bila perlu.
6. Jalankan `npm run validate-content`.

## Menambah hidden syntax

1. Tambah `SyntaxDef` dengan efek `regularizationBonus` atau `learningRateBonus`.
2. Berikan sebagai hadiah musuh.
3. Uji dampaknya di layar Korteks: bandingkan gap sebelum dan sesudah.
