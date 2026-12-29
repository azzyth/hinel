import { describe, expect, it } from 'vitest';
import { createInitialState } from '../../../state/initial';
import { migrateSave, SAVE_VERSION, toSaveData } from '../save';

describe('save', () => {
  it('migrasi v1 menambahkan insight', () => {
    const initial = createInitialState(1);
    const v1 = {
      version: 1,
      savedAt: 0,
      player: {
        scrap: 5,
        xp: 0,
        level: 1,
        inventory: {},
        flags: {},
      },
      robot: initial.robot,
      defeatedEnemyIds: [],
      roomId: 'workshop-hub',
      seed: 1,
    };

    const migrated = migrateSave(v1);

    expect(migrated?.version).toBe(SAVE_VERSION);
    expect(migrated?.player.insight).toBe(0);
    expect(migrated?.player.scrap).toBe(5);
  });

  it('menolak save tanpa versi yang dikenal', () => {
    expect(migrateSave({ version: 99 })).toBeNull();
    expect(migrateSave(null)).toBeNull();
    expect(migrateSave('bukan save')).toBeNull();
  });

  it('menyimpan ruangan aktif terakhir', () => {
    const state = createInitialState(2);
    state.scenes = [{ kind: 'room', roomId: 'mind-dungeon' }];

    const data = toSaveData(state);

    expect(data.roomId).toBe('mind-dungeon');
    expect(data.version).toBe(SAVE_VERSION);
  });
});
