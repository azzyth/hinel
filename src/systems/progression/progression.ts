import type { EnemyDef } from '../../types/content';
import type { PlayerState, RobotState } from '../../types/game';

export function xpForNextLevel(level: number): number {
  return level * 100;
}

export function grantXp(player: PlayerState, amount: number): PlayerState {
  let xp = player.xp + amount;
  let level = player.level;

  while (xp >= xpForNextLevel(level)) {
    xp -= xpForNextLevel(level);
    level += 1;
  }

  return { ...player, xp, level };
}

export function unlockEnemyRewards(robot: RobotState, enemy: EnemyDef): RobotState {
  const techniques = new Set(robot.unlockedTechniques);
  const syntax = new Set(robot.equippedSyntax);

  if (enemy.rewards.techniqueId) techniques.add(enemy.rewards.techniqueId);
  if (enemy.rewards.syntaxId) syntax.add(enemy.rewards.syntaxId);

  return {
    ...robot,
    unlockedTechniques: [...techniques],
    equippedSyntax: [...syntax],
  };
}
