import { create } from 'zustand';
import { enemiesById, itemsById, roomsById } from '../content';
import { evaluateCondition } from '../engine/flags/evaluate';
import { CORTEX_STATUS_LABEL } from '../shared/labels';
import {
  clearSavedGame,
  loadFromStorage,
  saveToStorage,
} from '../engine/save/save';
import {
  applyBattleAction,
  finishBattle as endBattle,
  startBattle as beginBattle,
} from '../systems/battle/battle';
import { trainCortex } from '../systems/cortex/train';
import { buyItem as purchaseItem } from '../systems/economy/shop';
import type { BattleAction } from '../systems/battle/battle';
import type { HotspotDef } from '../types/content';
import type { GameState } from '../types/game';
import {
  advanceDialogue as advance,
  chooseDialogueOption as choose,
  startDialogue as beginDialogue,
} from './dialogueController';
import { createInitialState, createNewGame } from './initial';

function freshSeed(): number {
  return Date.now() % 2147483647;
}

function percent(value: number): string {
  return `${Math.round(value * 100)}%`;
}

export interface GameStore extends GameState {
  notice: string | null;
  newGame(): void;
  loadGame(): void;
  saveGame(): void;
  goToTitle(): void;
  resetGame(): void;
  openRoom(roomId: string): void;
  openMenu(): void;
  openGallery(): void;
  closeScene(): void;
  interactHotspot(hotspot: HotspotDef): void;
  startDialogue(graphId: string): void;
  advanceDialogue(): void;
  chooseDialogueOption(index: number): void;
  startBattle(enemyId: string): void;
  battleAction(action: BattleAction): void;
  finishBattle(): void;
  trainRobot(): void;
  useItem(itemId: string): void;
  buyItem(itemId: string): void;
  setNotice(message: string): void;
  clearNotice(): void;
}

export const useGameStore = create<GameStore>()((set, get) => ({
  ...createInitialState(freshSeed()),
  notice: null,

  newGame: () => {
    const game = createNewGame(freshSeed());
    set({ ...beginDialogue(game, 'intro-bab1'), notice: null });
  },

  loadGame: () => {
    const data = loadFromStorage();
    if (!data) {
      set({ notice: 'Tidak ada save yang bisa dimuat.' });
      return;
    }
    set({
      player: data.player,
      robot: data.robot,
      defeatedEnemyIds: data.defeatedEnemyIds,
      seed: data.seed,
      scenes: [{ kind: 'room', roomId: data.roomId }],
      dialogue: null,
      battle: null,
      lastSavedAt: data.savedAt,
      notice: 'Save dimuat.',
    });
  },

  saveGame: () => {
    const saved = saveToStorage(get());
    set({ lastSavedAt: saved.savedAt, notice: 'Progres tersimpan.' });
  },

  goToTitle: () => {
    set({
      scenes: [{ kind: 'title' }],
      dialogue: null,
      battle: null,
      notice: null,
    });
  },

  resetGame: () => {
    clearSavedGame();
    set({ ...createInitialState(freshSeed()), notice: 'Save dihapus.' });
  },

  openRoom: (roomId) => {
    if (!roomsById[roomId]) return;
    set({ scenes: [{ kind: 'room', roomId }], dialogue: null, battle: null, notice: null });
  },

  openMenu: () => {
    set((state) => ({ scenes: [...state.scenes, { kind: 'menu' }] }));
  },

  openGallery: () => {
    set((state) => ({ scenes: [...state.scenes, { kind: 'gallery' }] }));
  },

  closeScene: () => {
    set((state) => (state.scenes.length > 1 ? { scenes: state.scenes.slice(0, -1) } : {}));
  },

  interactHotspot: (hotspot) => {
    const state = get();
    const context = { flags: state.player.flags, inventory: state.player.inventory };

    if (hotspot.condition && !evaluateCondition(hotspot.condition, context)) {
      set({ notice: 'Belum bisa diakses.' });
      return;
    }

    if (hotspot.dialogueId) {
      get().startDialogue(hotspot.dialogueId);
      return;
    }

    switch (hotspot.action.kind) {
      case 'goto-room':
        get().openRoom(hotspot.action.roomId);
        break;
      case 'start-dialogue':
        get().startDialogue(hotspot.action.dialogueId);
        break;
      case 'start-battle':
        get().startBattle(hotspot.action.enemyId);
        break;
      case 'save':
        get().saveGame();
        break;
      case 'train':
        get().trainRobot();
        break;
      case 'shop':
        set({ notice: 'Toko belum dibuka pada fase kerangka.' });
        break;
      case 'none':
        break;
    }
  },

  startDialogue: (graphId) => {
    set((state) => beginDialogue(state, graphId));
  },

  advanceDialogue: () => {
    set((state) => advance(state));
  },

  chooseDialogueOption: (index) => {
    set((state) => choose(state, index));
  },

  startBattle: (enemyId) => {
    set((state) => beginBattle(state, enemyId));
  },

  battleAction: (action) => {
    set((state) => applyBattleAction(state, action));
  },

  finishBattle: () => {
    const state = get();
    const battle = state.battle;
    if (!battle) return;

    const enemy = enemiesById[battle.enemyId];
    const finished = endBattle(state);

    if (battle.phase === 'victory' && enemy?.defeatDialogueId) {
      set(beginDialogue(finished, enemy.defeatDialogueId));
      return;
    }

    set(finished);
  },

  trainRobot: () => {
    const state = get();
    const cortex = trainCortex(state.robot.cortex, 'training-sim', state.seed);
    set({
      robot: { ...state.robot, cortex },
      notice: `Sesi latihan: train ${percent(cortex.metrics.trainAccuracy)}, validation ${percent(
        cortex.metrics.validationAccuracy,
      )}, status ${CORTEX_STATUS_LABEL[cortex.status]}.`,
    });
  },

  useItem: (itemId) => {
    const state = get();
    const item = itemsById[itemId];
    const count = state.player.inventory[itemId] ?? 0;
    if (!item || count <= 0) {
      set({ notice: 'Item tidak tersedia.' });
      return;
    }

    const robot =
      item.effect.kind === 'heal'
        ? { ...state.robot, hp: Math.min(state.robot.frame.maxHp, state.robot.hp + item.effect.amount) }
        : {
            ...state.robot,
            compute: Math.min(
              state.robot.frame.maxCompute,
              state.robot.compute + item.effect.amount,
            ),
          };

    set({
      robot,
      player: {
        ...state.player,
        inventory: { ...state.player.inventory, [itemId]: count - 1 },
      },
      notice: `${item.name} digunakan.`,
    });
  },

  buyItem: (itemId) => {
    const next = purchaseItem(get(), itemId);
    if (next.player.scrap === get().player.scrap) {
      set({ notice: 'Scrap tidak cukup.' });
      return;
    }
    set({ ...next, notice: 'Item dibeli.' });
  },

  setNotice: (message) => set({ notice: message }),

  clearNotice: () => set({ notice: null }),
}));
