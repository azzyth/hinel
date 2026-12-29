import type { Sample } from './dataset';

export type Label = 0 | 1;

export interface Classifier {
  fit(samples: Sample[]): void;
  predict(features: [number, number], memorization: number): Label;
}

function distance(a: [number, number], b: [number, number]): number {
  return Math.hypot(a[0] - b[0], a[1] - b[1]);
}

function centroidOf(samples: Sample[], label: Label): [number, number] | null {
  let sx = 0;
  let sy = 0;
  let count = 0;
  for (const sample of samples) {
    if (sample.label !== label) continue;
    sx += sample.features[0];
    sy += sample.features[1];
    count += 1;
  }
  if (count === 0) return null;
  return [sx / count, sy / count];
}

/**
 * Model dasar deterministik: nearest-centroid yang dicampur dengan memorisasi
 * sampel latih. `memorization` 0 = generalisasi murni, 1 = menghafal.
 */
export class PrototypeClassifier implements Classifier {
  private centroids: Record<Label, [number, number]> = { 0: [-1, -1], 1: [1, 1] };
  private samples: Sample[] = [];

  fit(samples: Sample[]): void {
    this.samples = samples;
    this.centroids = {
      0: centroidOf(samples, 0) ?? [-1, -1],
      1: centroidOf(samples, 1) ?? [1, 1],
    };
  }

  predict(features: [number, number], memorization: number): Label {
    if (this.samples.length === 0) return 0;

    const d0 = distance(features, this.centroids[0]);
    const d1 = distance(features, this.centroids[1]);
    const centroidProbability = 1 / (1 + Math.exp(-(d0 - d1) * 1.4));

    let nearest = this.samples[0];
    let nearestDistance = Number.POSITIVE_INFINITY;
    for (const sample of this.samples) {
      const d = distance(features, sample.features);
      if (d < nearestDistance) {
        nearestDistance = d;
        nearest = sample;
      }
    }

    const memorizedProbability = nearest.label;
    const probability =
      (1 - memorization) * centroidProbability + memorization * memorizedProbability;
    return probability >= 0.5 ? 1 : 0;
  }
}
