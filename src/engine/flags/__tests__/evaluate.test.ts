import { describe, expect, it } from 'vitest';
import { evaluateCondition } from '../evaluate';
import type { ConditionContext } from '../evaluate';

const context: ConditionContext = {
  flags: { seen: true, level: 3, chapter: 'dua' },
  inventory: { 'item-repair-kit': 2 },
};

describe('evaluateCondition', () => {
  it('membaca flag boolean dan nilai eksplisit', () => {
    expect(evaluateCondition({ kind: 'flag', key: 'seen' }, context)).toBe(true);
    expect(evaluateCondition({ kind: 'flag', key: 'chapter', equals: 'dua' }, context)).toBe(true);
    expect(evaluateCondition({ kind: 'flag', key: 'missing' }, context)).toBe(false);
  });

  it('membandingkan angka dan item', () => {
    expect(evaluateCondition({ kind: 'gte', key: 'level', value: 3 }, context)).toBe(true);
    expect(evaluateCondition({ kind: 'gte', key: 'level', value: 4 }, context)).toBe(false);
    expect(
      evaluateCondition({ kind: 'hasItem', itemId: 'item-repair-kit', count: 2 }, context),
    ).toBe(true);
    expect(
      evaluateCondition({ kind: 'hasItem', itemId: 'item-repair-kit', count: 3 }, context),
    ).toBe(false);
  });

  it('mendukung not, all, dan any', () => {
    expect(evaluateCondition({ kind: 'not', condition: { kind: 'flag', key: 'seen' } }, context)).toBe(
      false,
    );
    expect(
      evaluateCondition(
        {
          kind: 'all',
          conditions: [
            { kind: 'flag', key: 'seen' },
            { kind: 'gte', key: 'level', value: 2 },
          ],
        },
        context,
      ),
    ).toBe(true);
    expect(
      evaluateCondition(
        {
          kind: 'any',
          conditions: [
            { kind: 'flag', key: 'missing' },
            { kind: 'gte', key: 'level', value: 2 },
          ],
        },
        context,
      ),
    ).toBe(true);
  });
});
