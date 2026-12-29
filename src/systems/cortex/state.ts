import type { CortexState, RobotState } from '../../types/game';

export function createInitialCortex(): CortexState {
  return {
    config: {
      learningRate: 1.4,
      regularization: 0.1,
      epochsPerTrain: 8,
    },
    epochsTrained: 0,
    metrics: {
      trainAccuracy: 0,
      validationAccuracy: 0,
      precision: 0,
      recall: 0,
      f1: 0,
      generalizationGap: 0,
    },
    status: 'untrained',
  };
}

export function createInitialRobot(): RobotState {
  return {
    name: 'HINEL-0',
    frame: {
      maxHp: 60,
      armor: 4,
      speed: 5,
      power: 10,
      maxCompute: 6,
    },
    hp: 60,
    compute: 6,
    cortex: createInitialCortex(),
    equippedSyntax: [],
    unlockedTechniques: [],
  };
}
