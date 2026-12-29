import type { FlagValue } from './game';

export type Condition =
  | { kind: 'flag'; key: string; equals?: FlagValue }
  | { kind: 'gte'; key: string; value: number }
  | { kind: 'hasItem'; itemId: string; count?: number }
  | { kind: 'not'; condition: Condition }
  | { kind: 'all'; conditions: Condition[] }
  | { kind: 'any'; conditions: Condition[] };

export interface CharacterDef {
  id: string;
  name: string;
  role: 'mc' | 'automaton' | 'npc' | 'boss';
  /** // TODO(story): biografi karakter */
  bio: string;
}

export type HotspotAction =
  | { kind: 'none' }
  | { kind: 'goto-room'; roomId: string }
  | { kind: 'start-dialogue'; dialogueId: string }
  | { kind: 'start-battle'; enemyId: string }
  | { kind: 'save' }
  | { kind: 'train' }
  | { kind: 'shop' };

export interface HotspotDef {
  id: string;
  label: string;
  description?: string;
  /** Posisi dalam persen terhadap panggung ruangan. */
  x: number;
  y: number;
  w: number;
  h: number;
  dialogueId?: string;
  condition?: Condition;
  action: HotspotAction;
}

export type RoomBackground = 'workshop' | 'district' | 'dungeon';

export interface RoomDef {
  id: string;
  name: string;
  background: RoomBackground;
  description: string;
  hotspots: HotspotDef[];
}

export type DialogueAction =
  | { kind: 'set-flag'; key: string; value: FlagValue }
  | { kind: 'add-item'; itemId: string; count: number }
  | { kind: 'add-scrap'; amount: number }
  | { kind: 'heal-robot' }
  | { kind: 'start-battle'; enemyId: string };

export interface DialogueOption {
  label: string;
  next: string;
  condition?: Condition;
  setFlag?: { key: string; value: FlagValue };
}

export type DialogueNode =
  | { id: string; type: 'line'; speaker: string; text: string; next?: string }
  | { id: string; type: 'choice'; prompt: string; options: DialogueOption[] }
  | { id: string; type: 'action'; action: DialogueAction; next?: string }
  | { id: string; type: 'end' };

export interface DialogueGraph {
  id: string;
  start: string;
  nodes: Record<string, DialogueNode>;
}

export interface BossPhase {
  name: string;
  atHpPercent: number;
  attackMultiplier: number;
  line: string;
}

export interface EnemyRewards {
  xp: number;
  scrap: number;
  insight: number;
  techniqueId?: string;
  syntaxId?: string;
  itemId?: string;
  rewardFlag?: { key: string; value: FlagValue };
}

export interface EnemyDef {
  id: string;
  name: string;
  kind: 'regular' | 'negafront';
  /** Archetype ML yang diwakili musuh, mis. "overfitting". */
  archetype: string;
  description: string;
  maxHp: number;
  attack: number;
  defense: number;
  /** Jumlah varian data. Setengah awal dianggap "sudah dilihat". */
  variantCount: number;
  phases: BossPhase[];
  rewards: EnemyRewards;
  defeatDialogueId?: string;
}

export interface TechniqueDef {
  id: string;
  name: string;
  description: string;
  effect: { kind: 'validation-bonus'; amount: number } | { kind: 'damage-bonus'; amount: number };
}

export interface SyntaxDef {
  id: string;
  name: string;
  description: string;
  effect: {
    regularizationBonus?: number;
    learningRateBonus?: number;
  };
}

export interface ItemDef {
  id: string;
  name: string;
  description: string;
  effect: { kind: 'heal'; amount: number } | { kind: 'compute'; amount: number };
  price: number;
}

export interface CurriculumEntry {
  slot: string;
  topic: string;
  bossArchetype: string;
  rewardType: string;
}
