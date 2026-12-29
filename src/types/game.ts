export type FlagValue = boolean | number | string;

export interface FrameStats {
  maxHp: number;
  armor: number;
  speed: number;
  power: number;
  maxCompute: number;
}

export interface CortexConfig {
  learningRate: number;
  regularization: number;
  epochsPerTrain: number;
}

export type CortexStatus = 'untrained' | 'underfit' | 'balanced' | 'overfit';

export interface CortexMetrics {
  trainAccuracy: number;
  validationAccuracy: number;
  precision: number;
  recall: number;
  f1: number;
  generalizationGap: number;
}

export interface CortexState {
  config: CortexConfig;
  epochsTrained: number;
  metrics: CortexMetrics;
  status: CortexStatus;
}

export interface RobotState {
  name: string;
  frame: FrameStats;
  hp: number;
  compute: number;
  cortex: CortexState;
  equippedSyntax: string[];
  unlockedTechniques: string[];
}

export interface PlayerState {
  scrap: number;
  insight: number;
  xp: number;
  level: number;
  inventory: Record<string, number>;
  flags: Record<string, FlagValue>;
}

export interface Scene {
  kind: 'title' | 'room' | 'battle' | 'menu' | 'gallery';
  roomId?: string;
}

export interface DialogueState {
  graphId: string;
  nodeId: string;
}

export type BattlePhase = 'player' | 'victory' | 'defeat';

export type BattleLogTone = 'info' | 'player' | 'enemy' | 'system' | 'reward';

export interface BattleLogEntry {
  round: number;
  text: string;
  tone: BattleLogTone;
}

export interface BattleRuntime {
  enemyId: string;
  round: number;
  enemyHp: number;
  enemyPhaseIndex: number;
  phase: BattlePhase;
  defending: boolean;
  seenVariants: number;
  unseenVariants: number;
  log: BattleLogEntry[];
  seed: number;
  rngCursor: number;
  rewardsGranted: boolean;
}

export interface GameState {
  player: PlayerState;
  robot: RobotState;
  scenes: Scene[];
  dialogue: DialogueState | null;
  battle: BattleRuntime | null;
  defeatedEnemyIds: string[];
  seed: number;
  lastSavedAt: number | null;
}
