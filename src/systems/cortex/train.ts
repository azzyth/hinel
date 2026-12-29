import { clamp } from '../../shared/math';
import type { CortexConfig, CortexState } from '../../types/game';
import { PrototypeClassifier } from './classifier';
import { generateDataset } from './dataset';
import { classifyStatus, computeCortexMetrics } from './metrics';

export interface TrainModifiers {
  regularizationBonus?: number;
  learningRateBonus?: number;
}

export function memorizationFor(
  epochs: number,
  config: CortexConfig,
  datasetSize: number,
  regularizationBonus = 0,
): number {
  const regularization = clamp(config.regularization + regularizationBonus, 0, 0.9);
  const raw = (epochs * config.learningRate) / Math.max(datasetSize, 1);
  return clamp(raw, 0, 1) * (1 - regularization);
}

export function trainCortex(
  cortex: CortexState,
  datasetKey: string,
  seed: number,
  modifiers: TrainModifiers = {},
): CortexState {
  const config: CortexConfig = {
    ...cortex.config,
    learningRate: Math.max(0.1, cortex.config.learningRate + (modifiers.learningRateBonus ?? 0)),
  };
  const dataset = generateDataset(seed, datasetKey);
  const classifier = new PrototypeClassifier();
  classifier.fit(dataset.train);

  const epochsTrained = cortex.epochsTrained + config.epochsPerTrain;
  const memorization = memorizationFor(
    epochsTrained,
    config,
    dataset.train.length,
    modifiers.regularizationBonus ?? 0,
  );
  const metrics = computeCortexMetrics(dataset, classifier, memorization);

  return {
    ...cortex,
    epochsTrained,
    metrics,
    status: classifyStatus(epochsTrained, metrics),
  };
}
