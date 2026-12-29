import { round2 } from '../../shared/math';
import type { CortexMetrics, CortexStatus } from '../../types/game';
import type { Classifier, Label } from './classifier';
import type { Dataset, Sample } from './dataset';

export interface ConfusionMatrix {
  tp: number;
  fp: number;
  tn: number;
  fn: number;
}

export function buildConfusion(
  samples: Sample[],
  classifier: Classifier,
  memorization: number,
): ConfusionMatrix {
  const matrix: ConfusionMatrix = { tp: 0, fp: 0, tn: 0, fn: 0 };

  for (const sample of samples) {
    const predicted = classifier.predict(sample.features, memorization);
    if (sample.label === 1 && predicted === 1) matrix.tp += 1;
    else if (sample.label === 0 && predicted === 1) matrix.fp += 1;
    else if (sample.label === 0 && predicted === 0) matrix.tn += 1;
    else matrix.fn += 1;
  }

  return matrix;
}

export function accuracyOf(matrix: ConfusionMatrix): number {
  const total = matrix.tp + matrix.fp + matrix.tn + matrix.fn;
  return total === 0 ? 0 : (matrix.tp + matrix.tn) / total;
}

export function precisionOf(matrix: ConfusionMatrix): number {
  const denominator = matrix.tp + matrix.fp;
  return denominator === 0 ? 0 : matrix.tp / denominator;
}

export function recallOf(matrix: ConfusionMatrix): number {
  const denominator = matrix.tp + matrix.fn;
  return denominator === 0 ? 0 : matrix.tp / denominator;
}

export function f1Of(precision: number, recall: number): number {
  if (precision + recall === 0) return 0;
  return (2 * precision * recall) / (precision + recall);
}

export function computeCortexMetrics(
  dataset: Dataset,
  classifier: Classifier,
  memorization: number,
): CortexMetrics {
  const trainMatrix = buildConfusion(dataset.train, classifier, memorization);
  const validationMatrix = buildConfusion(dataset.validation, classifier, memorization);

  const trainAccuracy = accuracyOf(trainMatrix);
  const validationAccuracy = accuracyOf(validationMatrix);
  const precision = precisionOf(validationMatrix);
  const recall = recallOf(validationMatrix);

  return {
    trainAccuracy: round2(trainAccuracy),
    validationAccuracy: round2(validationAccuracy),
    precision: round2(precision),
    recall: round2(recall),
    f1: round2(f1Of(precision, recall)),
    generalizationGap: round2(trainAccuracy - validationAccuracy),
  };
}

export function classifyStatus(epochsTrained: number, metrics: CortexMetrics): CortexStatus {
  if (epochsTrained <= 0) return 'untrained';
  if (metrics.trainAccuracy < 0.7 && metrics.validationAccuracy < 0.7) return 'underfit';
  if (metrics.generalizationGap >= 0.1) return 'overfit';
  return 'balanced';
}

export function predictLabel(classifier: Classifier, sample: Sample): Label {
  return classifier.predict(sample.features, 0);
}
