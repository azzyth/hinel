import { hashString, randomAt } from '../../engine/rng/random';

export interface Sample {
  features: [number, number];
  label: 0 | 1;
}

export interface Dataset {
  train: Sample[];
  validation: Sample[];
}

export const TRAIN_NOISE = 0.14;

/**
 * Dataset sintetis deterministik per musuh. Data latih mengandung label noise
 * sehingga model yang menghafal (memorization tinggi) akan gagal di validasi.
 */
export function generateDataset(seed: number, key: string, size = 80): Dataset {
  const baseSeed = (seed ^ hashString(key)) >>> 0;
  const samples: Sample[] = [];
  let cursor = 0;

  for (let index = 0; index < size; index += 1) {
    const label: 0 | 1 = randomAt(baseSeed, cursor) < 0.5 ? 0 : 1;
    cursor += 1;

    const center = label === 1 ? 1.1 : -1.1;
    const x = center + (randomAt(baseSeed, cursor) - 0.5) * 2.4;
    cursor += 1;
    const y = center + (randomAt(baseSeed, cursor) - 0.5) * 2.4;
    cursor += 1;

    samples.push({ features: [x, y], label });
  }

  const cut = Math.floor(size * 0.7);
  const train = samples.slice(0, cut).map((sample, index) => {
    const noisy = randomAt(baseSeed, 9000 + index) < TRAIN_NOISE;
    if (!noisy) return sample;
    return { ...sample, label: (sample.label === 1 ? 0 : 1) as 0 | 1 };
  });

  return { train, validation: samples.slice(cut) };
}
