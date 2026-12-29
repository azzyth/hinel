import { describe, expect, it } from 'vitest';
import { createInitialState } from '../../../state/initial';
import type { GameState } from '../../../types/game';
import { applyBattleAction, startBattle } from '../battle';

function attackTwice(state: GameState): GameState {
  const first = applyBattleAction(state, { kind: 'attack' });
  return applyBattleAction(first, { kind: 'attack' });
}

describe('pertempuran', () => {
  it('deterministik untuk seed dan urutan aksi yang sama', () => {
    const started = startBattle(createInitialState(123), 'scrap-hound');
    expect(started.battle).not.toBeNull();

    const a = attackTwice(started);
    const b = attackTwice(started);

    expect(a.battle?.enemyHp).toBe(b.battle?.enemyHp);
    expect(a.robot.hp).toBe(b.robot.hp);
    expect(a.battle?.log).toEqual(b.battle?.log);
  });

  it('serangan mengurangi HP musuh', () => {
    const started = startBattle(createInitialState(5), 'scrap-hound');
    const next = applyBattleAction(started, { kind: 'attack' });

    expect(next.battle?.enemyHp).toBeLessThan(started.battle!.enemyHp);
  });

  it('hadiah kemenangan hanya diberikan sekali', () => {
    const base = createInitialState(9);
    const buffed: GameState = {
      ...base,
      robot: {
        ...base.robot,
        hp: 1000,
        frame: { ...base.robot.frame, power: 200 },
      },
    };

    let state = startBattle(buffed, 'scrap-hound');
    for (let index = 0; index < 20 && state.battle?.phase === 'player'; index += 1) {
      state = applyBattleAction(state, { kind: 'attack' });
    }

    expect(state.battle?.phase).toBe('victory');
    expect(state.player.flags['story.bab1.side-mob']).toBe(true);
    const xpAfterVictory = state.player.xp;
    const scrapAfterVictory = state.player.scrap;

    state = applyBattleAction(state, { kind: 'attack' });

    expect(state.player.xp).toBe(xpAfterVictory);
    expect(state.player.scrap).toBe(scrapAfterVictory);
  });

  it('membatasi aksi ketika compute tidak cukup', () => {
    const started = startBattle(createInitialState(11), 'scrap-hound');
    const drained: GameState = { ...started, robot: { ...started.robot, compute: 0 } };
    const next = applyBattleAction(drained, { kind: 'train' });

    expect(next.robot.compute).toBe(0);
    expect(next.battle?.round).toBe(started.battle?.round);
  });
});
