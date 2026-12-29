import { z } from 'zod';
import type { Condition } from '../../types/content';

const flagValueSchema = z.union([z.boolean(), z.number(), z.string()]);

export const conditionSchema: z.ZodType<Condition> = z.lazy(() =>
  z.union([
    z.object({
      kind: z.literal('flag'),
      key: z.string().min(1),
      equals: flagValueSchema.optional(),
    }),
    z.object({ kind: z.literal('gte'), key: z.string().min(1), value: z.number() }),
    z.object({
      kind: z.literal('hasItem'),
      itemId: z.string().min(1),
      count: z.number().int().nonnegative().optional(),
    }),
    z.object({ kind: z.literal('not'), condition: conditionSchema }),
    z.object({ kind: z.literal('all'), conditions: z.array(conditionSchema) }),
    z.object({ kind: z.literal('any'), conditions: z.array(conditionSchema) }),
  ]),
);

export const characterSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  role: z.enum(['mc', 'automaton', 'npc', 'boss']),
  bio: z.string(),
});

const hotspotActionSchema = z.union([
  z.object({ kind: z.literal('none') }),
  z.object({ kind: z.literal('goto-room'), roomId: z.string().min(1) }),
  z.object({ kind: z.literal('start-dialogue'), dialogueId: z.string().min(1) }),
  z.object({ kind: z.literal('start-battle'), enemyId: z.string().min(1) }),
  z.object({ kind: z.literal('save') }),
  z.object({ kind: z.literal('train') }),
  z.object({ kind: z.literal('shop') }),
]);

export const hotspotSchema = z.object({
  id: z.string().min(1),
  label: z.string().min(1),
  description: z.string().optional(),
  x: z.number().min(0).max(100),
  y: z.number().min(0).max(100),
  w: z.number().positive().max(100),
  h: z.number().positive().max(100),
  dialogueId: z.string().optional(),
  condition: conditionSchema.optional(),
  action: hotspotActionSchema,
});

export const roomSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  background: z.enum(['workshop', 'district', 'dungeon']),
  description: z.string(),
  hotspots: z.array(hotspotSchema),
});

const dialogueActionSchema = z.union([
  z.object({ kind: z.literal('set-flag'), key: z.string().min(1), value: flagValueSchema }),
  z.object({ kind: z.literal('add-item'), itemId: z.string().min(1), count: z.number().int().positive() }),
  z.object({ kind: z.literal('add-scrap'), amount: z.number().int().nonnegative() }),
  z.object({ kind: z.literal('heal-robot') }),
  z.object({ kind: z.literal('start-battle'), enemyId: z.string().min(1) }),
]);

const dialogueOptionSchema = z.object({
  label: z.string().min(1),
  next: z.string().min(1),
  condition: conditionSchema.optional(),
  setFlag: z
    .object({ key: z.string().min(1), value: flagValueSchema })
    .optional(),
});

const dialogueNodeSchema = z.union([
  z.object({
    id: z.string().min(1),
    type: z.literal('line'),
    speaker: z.string().min(1),
    text: z.string(),
    next: z.string().optional(),
  }),
  z.object({
    id: z.string().min(1),
    type: z.literal('choice'),
    prompt: z.string(),
    options: z.array(dialogueOptionSchema).min(1),
  }),
  z.object({
    id: z.string().min(1),
    type: z.literal('action'),
    action: dialogueActionSchema,
    next: z.string().optional(),
  }),
  z.object({ id: z.string().min(1), type: z.literal('end') }),
]);

export const dialogueGraphSchema = z.object({
  id: z.string().min(1),
  start: z.string().min(1),
  nodes: z.record(dialogueNodeSchema),
});

const bossPhaseSchema = z.object({
  name: z.string().min(1),
  atHpPercent: z.number().min(0).max(1),
  attackMultiplier: z.number().positive(),
  line: z.string(),
});

const enemyRewardsSchema = z.object({
  xp: z.number().int().nonnegative(),
  scrap: z.number().int().nonnegative(),
  insight: z.number().int().nonnegative(),
  techniqueId: z.string().optional(),
  syntaxId: z.string().optional(),
  itemId: z.string().optional(),
  rewardFlag: z
    .object({ key: z.string().min(1), value: flagValueSchema })
    .optional(),
});

export const enemySchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  kind: z.enum(['regular', 'negafront']),
  archetype: z.string().min(1),
  description: z.string(),
  maxHp: z.number().positive(),
  attack: z.number().nonnegative(),
  defense: z.number().nonnegative(),
  variantCount: z.number().int().min(2),
  phases: z.array(bossPhaseSchema).min(1),
  rewards: enemyRewardsSchema,
  defeatDialogueId: z.string().optional(),
});

export const techniqueSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  description: z.string(),
  effect: z.union([
    z.object({ kind: z.literal('validation-bonus'), amount: z.number() }),
    z.object({ kind: z.literal('damage-bonus'), amount: z.number() }),
  ]),
});

export const syntaxSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  description: z.string(),
  effect: z.object({
    regularizationBonus: z.number().optional(),
    learningRateBonus: z.number().optional(),
  }),
});

export const itemSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  description: z.string(),
  effect: z.union([
    z.object({ kind: z.literal('heal'), amount: z.number().positive() }),
    z.object({ kind: z.literal('compute'), amount: z.number().positive() }),
  ]),
  price: z.number().int().nonnegative(),
});

export const curriculumEntrySchema = z.object({
  slot: z.string().min(1),
  topic: z.string().min(1),
  bossArchetype: z.string().min(1),
  rewardType: z.string().min(1),
});
