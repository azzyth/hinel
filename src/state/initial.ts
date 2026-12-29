import { createInitialRobot } from '../systems/cortex/state';
import type { GameState } from '../types/game';

export function createInitialState(seed: number): GameState {
  return {
    player: {
      scrap: 0,
      insight: 0,
      xp: 0,
      level: 1,
      inventory: { 'item-repair-kit': 1 },
      flags: {},
    },
    robot: createInitialRobot(),
    scenes: [{ kind: 'title' }],
    dialogue: null,
    battle: null,
    defeatedEnemyIds: [],
    seed,
    lastSavedAt: null,
  };
}

export function createNewGame(seed: number): GameState {
  return {
    ...createInitialState(seed),
    scenes: [{ kind: 'room', roomId: 'workshop-hub' }],
  };
}
