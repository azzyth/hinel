# 02 — Korteks

Korteks adalah otak automaton. Ia punya tiga lapisan:

| Lapisan | Isi |
|---|---|
| **Frame** | HP, armor, speed, power, compute |
| **Cortex** | konfigurasi belajar, epoch, metrik, status |
| **Syntax** | fragmen kode yang mengubah cara belajar |

## Dataset

Setiap musuh menghasilkan dataset sintetis deterministik:

- 2 fitur kontinu, 2 kelas.
- Split 70% latih / 30% validasi.
- **14% label noise pada data latih.**
- Data validasi bersih.

Label noise inilah yang membuat memorisasi berbahaya. Model yang menghafal sampel latih ikut menghafal label yang salah.

## Model

`PrototypeClassifier`:

1. Menghitung centroid per kelas dari data latih.
2. Memprediksi dengan campuran dua sinyal:
   - probabilitas berbasis jarak ke centroid (generalisasi),
   - label sampel latih terdekat (memorization).

`memorization = clamp((epochs × learningRate) / n_train, 0, 1) × (1 − regularization)`

- `regularization` tinggi → memorization rendah.
- Hidden syntax seperti `split_bersih()` menambah regularisasi.
- `early_stop()` menurunkan learning rate efektif.

## Metrik

Dihitung nyata dari confusion matrix:

- accuracy = (TP + TN) / total
- precision = TP / (TP + FP)
- recall = TP / (TP + FN)
- F1 = 2PR / (P + R)
- generalization gap = train accuracy − validation accuracy

## Status

| Status | Syarat |
|---|---|
| `untrained` | epoch = 0 |
| `underfit` | train dan validation < 70% |
| `overfit` | gap ≥ 10 poin |
| `balanced` | sisanya |

## Mengapa penting di pertempuran

Setiap serangan memilih varian data:

- Setengah varian awal dianggap **terlihat** → memakai train accuracy.
- Sisanya **tak terlihat** → memakai validation accuracy.

Model yang overfit menghancurkan varian terlihat dan gagal pada varian baru. Pemain merasakan bias–variance tanpa perlu membaca definisinya.

## Titik perluasan

- Ganti `Classifier` dengan logistic regression atau decision tree tanpa mengubah aturan permainan.
- Tambah visualisasi decision boundary.
- Tambah syntax aktif (feature engineering, augmentation, ensemble).
