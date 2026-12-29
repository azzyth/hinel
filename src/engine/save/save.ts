import type { GameState, PlayerState, RobotState } from '../../types/game';

export const SAVE_VERSION = 2;
export const SAVE_KEY = 'hinel.save';

export interface SaveData {
  version: number;
  savedAt: number;
  player: PlayerState;
  robot: RobotState;
  defeatedEnemyIds: string[];
  roomId: string;
  seed: number;
}

type RawSave = Record<string, any>;

type Migration = (raw: RawSave) => RawSave;

/**
 * Rantai migrasi. Setiap versi lama harus punya tepat satu langkah menuju
 * versi berikutnya. Jangan mengubah save lama secara langsung.
 */
const migrations: Record<number, Migration> = {
  1: (raw) => ({
    ...raw,
    version: 2,
    player: {
      ...(raw.player ?? {}),
      insight: raw.player?.insight ?? 0,
    },
  }),
};

export function toSaveData(state: GameState): SaveData {
  const roomScene = [...state.scenes].reverse().find((scene) => scene.roomId);
  return {
    version: SAVE_VERSION,
    savedAt: Date.now(),
    player: state.player,
    robot: state.robot,
    defeatedEnemyIds: state.defeatedEnemyIds,
    roomId: roomScene?.roomId ?? 'workshop-hub',
    seed: state.seed,
  };
}

export function migrateSave(raw: unknown): SaveData | null {
  if (!raw || typeof raw !== 'object') return null;

  let data = raw as RawSave;
  let guard = 0;

  while (typeof data.version === 'number' && data.version < SAVE_VERSION) {
    const migrate = migrations[data.version];
    if (!migrate || guard > 10) return null;
    data = migrate(data);
    guard += 1;
  }

  if (data.version !== SAVE_VERSION) return null;
  if (!data.player || !data.robot) return null;

  return data as SaveData;
}

export function saveToStorage(state: GameState): SaveData {
  const data = toSaveData(state);
  if (typeof localStorage !== 'undefined') {
    localStorage.setItem(SAVE_KEY, JSON.stringify(data));
  }
  return data;
}

export function loadFromStorage(): SaveData | null {
  if (typeof localStorage === 'undefined') return null;
  const raw = localStorage.getItem(SAVE_KEY);
  if (!raw) return null;
  try {
    return migrateSave(JSON.parse(raw));
  } catch {
    return null;
  }
}

export function hasSavedGame(): boolean {
  if (typeof localStorage === 'undefined') return false;
  return localStorage.getItem(SAVE_KEY) !== null;
}

export function clearSavedGame(): void {
  if (typeof localStorage !== 'undefined') {
    localStorage.removeItem(SAVE_KEY);
  }
}
