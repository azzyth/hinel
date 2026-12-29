import { describe, expect, it } from 'vitest';
import { PrototypeClassifier } from '../classifier';
import { generateDataset } from '../dataset';
import {
  accuracyOf,
  buildConfusion,
  classifyStatus,
  computeCortexMetrics,
  precisionOf,
  recallOf,
} from '../metrics';
import { createInitialCortex } from '../state';
import { trainCortex } from '../train';
import type { CortexMetrics } from '../../../types/game';

function metricsOf(overrides: Partial<CortexMetrics>): CortexMetrics {
  return {
    trainAccuracy: 0,
    validationAccuracy: 0,
    precision: 0,
    recall: 0,
    f1: 0,
    generalizationGap: 0,
    ...overrides,
  };
}

describe('dataset', () => {
  it('deterministik untuk seed dan kunci yang sama', () => {
    expect(generateDataset(7, 'enemy-x')).toEqual(generateDataset(7, 'enemy-x'));
  });

  it('membagi data 70/30', () => {
    const dataset = generateDataset(7, 'enemy-x', 100);
    expect(dataset.train).toHaveLength(70);
    expect(dataset.validation).toHaveLength(30);
  });

  it('contoh latih mengandung label noise', () => {
    const dataset = generateDataset(7, 'enemy-x', 100);
    const flipped = dataset.train.filter(
      (sample) => (sample.features[0] > 0 && sample.label === 0) || (sample.features[0] < 0 && sample.label === 1),
    );
    expect(flipped.length).toBeGreaterThan(0);
  });
});

describe('metrics', () => {
  it('menghitung confusion matrix dan metrik dasar', () => {
    const samples = [
      { features: [0, 0] as [number, number], label: 1 as const },
      { features: [0, 0] as [number, number], label: 0 as const },
    ];
    const classifier = { fit: () => undefined, predict: () => 1 as const };

    const matrix = buildConfusion(samples, classifier, 0);
    expect(matrix).toEqual({ tp: 1, fp: 1, tn: 0, fn: 0 });
    expect(accuracyOf(matrix)).toBe(0.5);
    expect(precisionOf(matrix)).toBe(0.5);
    expect(recallOf(matrix)).toBe(1);
  });

  it('mengklasifikasikan status korteks', () => {
    expect(classifyStatus(0, metricsOf({}))).toBe('untrained');
    expect(classifyStatus(8, metricsOf({ trainAccuracy: 0.5, validationAccuracy: 0.5 }))).toBe('underfit');
    expect(classifyStatus(8, metricsOf({ trainAccuracy: 0.95, validationAccuracy: 0.6, generalizationGap: 0.35 }))).toBe(
      'overfit',
    );
    expect(classifyStatus(8, metricsOf({ trainAccuracy: 0.85, validationAccuracy: 0.82, generalizationGap: 0.03 }))).toBe(
      'balanced',
    );
  });

  it('memorization memperlebar generalization gap', () => {
    const dataset = generateDataset(42, 'nf-shifter');
    const classifier = new PrototypeClassifier();
    classifier.fit(dataset.train);

    const generalized = computeCortexMetrics(dataset, classifier, 0);
    const memorized = computeCortexMetrics(dataset, classifier, 1);

    expect(memorized.trainAccuracy).toBeGreaterThanOrEqual(generalized.trainAccuracy);
    expect(memorized.generalizationGap).toBeGreaterThan(generalized.generalizationGap);
  });
});

describe('training', () => {
  it('menambah epoch dan menghasilkan metrik valid', () => {
    const trained = trainCortex(createInitialCortex(), 'nf-shifter', 42);

    expect(trained.epochsTrained).toBe(8);
    expect(trained.status).not.toBe('untrained');
    expect(trained.metrics.trainAccuracy).toBeGreaterThanOrEqual(0);
    expect(trained.metrics.trainAccuracy).toBeLessThanOrEqual(1);
    expect(trained.metrics.validationAccuracy).toBeGreaterThanOrEqual(0);
    expect(trained.metrics.validationAccuracy).toBeLessThanOrEqual(1);
  });

  it('regularisasi menurunkan memorization', () => {
    const standard = trainCortex(createInitialCortex(), 'nf-shifter', 42);
    const regularized = trainCortex(createInitialCortex(), 'nf-shifter', 42, {
      regularizationBonus: 0.5,
    });

    expect(regularized.metrics.generalizationGap).toBeLessThanOrEqual(
      standard.metrics.generalizationGap,
    );
  });
});
