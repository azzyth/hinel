import type { Condition } from '../../types/content';
import type { FlagValue } from '../../types/game';

export interface ConditionContext {
  flags: Record<string, FlagValue>;
  inventory: Record<string, number>;
}

export function evaluateCondition(condition: Condition, context: ConditionContext): boolean {
  switch (condition.kind) {
    case 'flag': {
      const value = context.flags[condition.key];
      return condition.equals === undefined ? Boolean(value) : value === condition.equals;
    }
    case 'gte': {
      const value = context.flags[condition.key];
      return typeof value === 'number' && value >= condition.value;
    }
    case 'hasItem':
      return (context.inventory[condition.itemId] ?? 0) >= (condition.count ?? 1);
    case 'not':
      return !evaluateCondition(condition.condition, context);
    case 'all':
      return condition.conditions.every((item) => evaluateCondition(item, context));
    case 'any':
      return condition.conditions.some((item) => evaluateCondition(item, context));
    default:
      return false;
  }
}
