import { enemiesById, itemsById, syntaxById, techniquesById } from '../../content';
import { hashString, randomAt } from '../../engine/rng/random';
import { CORTEX_STATUS_LABEL } from '../../shared/labels';
import { clamp } from '../../shared/math';
import type { EnemyDef } from '../../types/content';
import type { BattleLogTone, BattleRuntime, GameState } from '../../types/game';
import { trainCortex } from '../cortex/train';
import { grantXp, unlockEnemyRewards } from '../progression/progression';

export type BattleAction =
  | { kind: 'attack' }
  | { kind: 'defend' }
  | { kind: 'train' }
  | { kind: 'analyze' }
  | { kind: 'item'; itemId: string };

export const TRAIN_COMPUTE_COST = 2;
export const ANALYZE_COMPUTE_COST = 1;

export function createBattle(enemy: EnemyDef, seed: number): BattleRuntime {
  return {
    enemyId: enemy.id,
    round: 1,
    enemyHp: enemy.maxHp,
    enemyPhaseIndex: 0,
    phase: 'player',
    defending: false,
    seenVariants: 0,
    unseenVariants: 0,
    log: [{ round: 1, text: `${enemy.name} muncul.`, tone: 'info' }],
    seed,
    rngCursor: 0,
    rewardsGranted: false,
  };
}

export function startBattle(state: GameState, enemyId: string): GameState {
  const enemy = enemiesById[enemyId];
  if (!enemy) return state;

  return {
    ...state,
    robot: { ...state.robot, compute: state.robot.frame.maxCompute },
    dialogue: null,
    scenes: [...state.scenes.filter((scene) => scene.kind !== 'battle'), { kind: 'battle' }],
    battle: createBattle(enemy, (state.seed ^ hashString(enemyId)) >>> 0),
  };
}

function addLog(state: GameState, text: string, tone: BattleLogTone): void {
  const battle = state.battle;
  if (!battle) return;
  battle.log = [...battle.log, { round: battle.round, text, tone }];
}

function techniqueBonus(state: GameState, kind: 'validation-bonus' | 'damage-bonus'): number {
  return state.robot.unlockedTechniques.reduce((sum, id) => {
    const technique = techniquesById[id];
    return sum + (technique?.effect.kind === kind ? technique.effect.amount : 0);
  }, 0);
}

function accuracyFor(state: GameState, isSeen: boolean): number {
  const cortex = state.robot.cortex;
  const base =
    cortex.status === 'untrained'
      ? 0.35
      : isSeen
        ? cortex.metrics.trainAccuracy
        : cortex.metrics.validationAccuracy;
  return clamp(base + techniqueBonus(state, 'validation-bonus'), 0.05, 0.99);
}

function advancePhase(state: GameState, enemy: EnemyDef): void {
  const battle = state.battle;
  if (!battle) return;

  const hpPercent = battle.enemyHp / enemy.maxHp;
  let index = battle.enemyPhaseIndex;

  while (index + 1 < enemy.phases.length && hpPercent <= enemy.phases[index + 1].atHpPercent) {
    index += 1;
    addLog(state, enemy.phases[index].line, 'enemy');
  }

  battle.enemyPhaseIndex = index;
}

function resolveVictory(state: GameState, enemy: EnemyDef): void {
  const battle = state.battle;
  if (!battle) return;

  battle.phase = 'victory';
  if (battle.rewardsGranted) return;
  battle.rewardsGranted = true;

  state.player = grantXp(state.player, enemy.rewards.xp);
  const inventory = { ...state.player.inventory };
  if (enemy.rewards.itemId) {
    inventory[enemy.rewards.itemId] = (inventory[enemy.rewards.itemId] ?? 0) + 1;
  }
  state.player = {
    ...state.player,
    scrap: state.player.scrap + enemy.rewards.scrap,
    insight: state.player.insight + enemy.rewards.insight,
    inventory,
  };
  state.robot = unlockEnemyRewards(state.robot, enemy);
  if (!state.defeatedEnemyIds.includes(enemy.id)) {
    state.defeatedEnemyIds = [...state.defeatedEnemyIds, enemy.id];
  }
  if (enemy.rewards.rewardFlag) {
    const { key, value } = enemy.rewards.rewardFlag;
    state.player = {
      ...state.player,
      flags: { ...state.player.flags, [key]: value },
    };
    addLog(state, `Catatan cerita diperbarui: ${key}.`, 'reward');
  }

  addLog(state, `${enemy.name} hancur. XP +${enemy.rewards.xp}, scrap +${enemy.rewards.scrap}.`, 'reward');
  if (enemy.rewards.techniqueId) {
    const technique = techniquesById[enemy.rewards.techniqueId];
    addLog(state, `Hidden technique diperoleh: ${technique?.name ?? enemy.rewards.techniqueId}.`, 'reward');
  }
  if (enemy.rewards.syntaxId) {
    const syntax = syntaxById[enemy.rewards.syntaxId];
    addLog(state, `Hidden syntax diperoleh: ${syntax?.name ?? enemy.rewards.syntaxId}.`, 'reward');
  }
}

function resolveAttack(state: GameState, enemy: EnemyDef): void {
  const battle = state.battle;
  if (!battle) return;

  const roll = randomAt(battle.seed, battle.rngCursor);
  battle.rngCursor += 1;

  const seenCount = Math.ceil(enemy.variantCount / 2);
  const variant = Math.floor(roll * enemy.variantCount);
  const isSeen = variant < seenCount;

  if (isSeen) battle.seenVariants += 1;
  else battle.unseenVariants += 1;

  const accuracy = accuracyFor(state, isSeen);
  const power = state.robot.frame.power + techniqueBonus(state, 'damage-bonus');
  const damage = Math.max(1, Math.round((power - enemy.defense * 0.4) * (0.55 + accuracy)));

  battle.enemyHp = Math.max(0, battle.enemyHp - damage);
  addLog(
    state,
    `${state.robot.name} menyerang varian ${isSeen ? 'terlihat' : 'tak terlihat'} — ${damage} damage (akurasi ${Math.round(accuracy * 100)}%).`,
    'player',
  );

  advancePhase(state, enemy);
  if (battle.enemyHp <= 0) resolveVictory(state, enemy);
}

function resolveEnemyTurn(state: GameState, enemy: EnemyDef): GameState {
  const battle = state.battle;
  if (!battle) return state;

  const phase = enemy.phases[battle.enemyPhaseIndex] ?? enemy.phases[0];
  const attack = Math.round(enemy.attack * phase.attackMultiplier);
  const mitigated = Math.max(1, attack - Math.round(state.robot.frame.armor * 0.5));
  const damage = battle.defending ? Math.ceil(mitigated / 2) : mitigated;

  state.robot = { ...state.robot, hp: Math.max(0, state.robot.hp - damage) };
  addLog(
    state,
    `${enemy.name} menyerang — ${damage} damage${battle.defending ? ' (ditahan)' : ''}.`,
    'enemy',
  );

  battle.defending = false;
  battle.round += 1;

  if (state.robot.hp <= 0) {
    battle.phase = 'defeat';
    addLog(state, `${state.robot.name} kehilangan kendali.`, 'enemy');
  }

  return state;
}

export function applyBattleAction(state: GameState, action: BattleAction): GameState {
  const battle = state.battle;
  if (!battle || battle.phase !== 'player') return state;

  const enemy = enemiesById[battle.enemyId];
  if (!enemy) return state;

  const next: GameState = { ...state, battle: { ...battle, log: [...battle.log] } };
  const activeBattle = next.battle!;

  switch (action.kind) {
    case 'attack':
      resolveAttack(next, enemy);
      break;

    case 'defend':
      activeBattle.defending = true;
      next.robot = {
        ...next.robot,
        compute: Math.min(next.robot.frame.maxCompute, next.robot.compute + 1),
      };
      addLog(next, `${next.robot.name} bersiap menahan serangan.`, 'system');
      break;

    case 'train': {
      if (next.robot.compute < TRAIN_COMPUTE_COST) {
        addLog(next, 'Compute tidak cukup untuk melatih korteks.', 'system');
        return next;
      }

      const regularizationBonus = next.robot.equippedSyntax.reduce((sum, id) => {
        return sum + (syntaxById[id]?.effect.regularizationBonus ?? 0);
      }, 0);
      const learningRateBonus = next.robot.equippedSyntax.reduce((sum, id) => {
        return sum + (syntaxById[id]?.effect.learningRateBonus ?? 0);
      }, 0);

      const trained = trainCortex(next.robot.cortex, enemy.id, activeBattle.seed, {
        regularizationBonus,
        learningRateBonus,
      });
      next.robot = {
        ...next.robot,
        cortex: trained,
        compute: next.robot.compute - TRAIN_COMPUTE_COST,
      };
      addLog(
        next,
        `Latihan: train ${Math.round(trained.metrics.trainAccuracy * 100)}%, validation ${Math.round(
          trained.metrics.validationAccuracy * 100,
        )}%, gap ${Math.round(trained.metrics.generalizationGap * 100)}%. Status: ${
          CORTEX_STATUS_LABEL[trained.status]
        }.`,
        'system',
      );
      break;
    }

    case 'analyze': {
      if (next.robot.compute < ANALYZE_COMPUTE_COST) {
        addLog(next, 'Compute tidak cukup untuk menganalisis.', 'system');
        return next;
      }
      const seenCount = Math.ceil(enemy.variantCount / 2);
      next.robot = { ...next.robot, compute: next.robot.compute - ANALYZE_COMPUTE_COST };
      addLog(
        next,
        `Analisis: ${seenCount} varian terlihat, ${enemy.variantCount - seenCount} varian tak terlihat. Fase aktif: ${enemy.phases[activeBattle.enemyPhaseIndex]?.name ?? '-'}.`,
        'system',
      );
      break;
    }

    case 'item': {
      const item = itemsById[action.itemId];
      const count = next.player.inventory[action.itemId] ?? 0;
      if (!item || count <= 0) {
        addLog(next, 'Item tidak tersedia.', 'system');
        return next;
      }

      if (item.effect.kind === 'heal') {
        next.robot = {
          ...next.robot,
          hp: Math.min(next.robot.frame.maxHp, next.robot.hp + item.effect.amount),
        };
      } else {
        next.robot = {
          ...next.robot,
          compute: Math.min(next.robot.frame.maxCompute, next.robot.compute + item.effect.amount),
        };
      }

      next.player = {
        ...next.player,
        inventory: { ...next.player.inventory, [action.itemId]: count - 1 },
      };
      addLog(next, `${item.name} digunakan.`, 'system');
      break;
    }
  }

  if (next.battle!.phase === 'victory') return next;
  return resolveEnemyTurn(next, enemy);
}

export function finishBattle(state: GameState): GameState {
  const battle = state.battle;
  if (!battle) return state;

  const scenes = state.scenes.filter((scene) => scene.kind !== 'battle');
  const hp =
    battle.phase === 'defeat'
      ? Math.max(1, Math.floor(state.robot.frame.maxHp / 2))
      : state.robot.hp;

  return {
    ...state,
    scenes,
    robot: { ...state.robot, hp, compute: state.robot.frame.maxCompute },
    battle: null,
    dialogue: null,
  };
}
