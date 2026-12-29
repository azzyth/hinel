import type { CurriculumEntry } from '../types/content';

/**
 * Kerangka kurikulum. Bab 1 memakai canon dari story workshop; bab berikutnya
 * masih struktural dan belum ditulis.
 */
export const curriculum: CurriculumEntry[] = [
  {
    slot: 'Prolog',
    topic: 'Apa itu belajar & data',
    bossArchetype: 'tutorial-manifestation',
    rewardType: 'frame-upgrade',
  },
  {
    slot: 'Bab 1 — Beep Bop',
    topic: 'Supervised learning & optimasi gradient',
    bossArchetype: 'syntax → shifter (supervised → clustering)',
    rewardType: 'tabular technique + regression syntax',
  },
  {
    slot: 'Bab 2',
    topic: 'Data leakage & validasi',
    bossArchetype: 'leakage-illusionist',
    rewardType: 'clean-split-syntax',
  },
  {
    slot: 'Bab 3',
    topic: 'Metrik: precision, recall, F1',
    bossArchetype: 'false-positive-phantom',
    rewardType: 'metric-targeting',
  },
  {
    slot: 'Bab 4',
    topic: 'Gradient descent & learning rate',
    bossArchetype: 'vanishing-gradient-wraith',
    rewardType: 'optimizer-syntax',
  },
  {
    slot: 'Bab 5',
    topic: 'Feature engineering',
    bossArchetype: 'distortion-beast',
    rewardType: 'feature-forge',
  },
  {
    slot: 'Bab 6',
    topic: 'Ensemble',
    bossArchetype: 'splintered-self',
    rewardType: 'ensemble-module',
  },
  {
    slot: 'Finale',
    topic: 'Generalisasi & pertanyaan AGI',
    bossArchetype: 'mc-negafront',
    rewardType: 'ending-branch',
  },
];
