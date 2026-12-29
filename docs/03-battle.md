# 03 — Pertempuran

## Alur

```
player command → resolve action → cek menang → enemy action → cek kalah → ronde berikutnya
```

Fase: `player`, `victory`, `defeat`.

## Perintah

| Perintah | Efek |
|---|---|
| **Serang** | Memilih varian data; damage diskalakan oleh akurasi yang relevan |
| **Latih** | 2 compute; menaikkan epoch, memperbarui metrik, berisiko overfit |
| **Analisis** | 1 compute; mengungkap jumlah varian terlihat/tak terlihat dan fase aktif |
| **Bertahan** | Mengurangi damage ronde ini; memulihkan 1 compute |
| **Item** | Memakai item dari inventaris |

## Damage

```
accuracy = clamp((status untrained ? 0.35 : varian terlihat ? train accuracy : validation accuracy)
                 + bonus teknik 'validation-bonus', 0.05, 0.99)
power    = frame.power + bonus teknik 'damage-bonus'
damage   = max(1, round((power − defense × 0.4) × (0.55 + accuracy)))
```

## Fase boss

Fase didefinisikan dengan `atHpPercent` menurun. Saat HP melewati ambang, fase berikutnya aktif, menaikkan pengali serangan dan (secara naratif) menekan generalisasi.

## Hadiah

Saat HP musuh mencapai 0:

- XP, scrap, insight.
- Item opsional.
- **Hidden technique** dan **hidden syntax** opsional.
- **`rewardFlag`** opsional: flag cerita yang diset saat menang, tanpa memaksa dialog.
- Musuh ditandai sebagai sudah dikalahkan.

Hadiah diberikan sekali per pertempuran (`rewardsGranted`).

## Kekalahan

HP robot 0 → `defeat`. Saat pemain melanjutkan, robot bangkit dengan 50% HP dan kembali ke ruangan sebelumnya.

## Determinisme

Seed = `state.seed XOR hash(enemyId)`. Setiap aksi menaikkan `rngCursor`. Urutan aksi yang sama menghasilkan hasil yang sama persis — dasar untuk test replay.
