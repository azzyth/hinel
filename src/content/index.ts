import {
  characterSchema,
  curriculumEntrySchema,
  dialogueGraphSchema,
  enemySchema,
  itemSchema,
  roomSchema,
  syntaxSchema,
  techniqueSchema,
} from '../data/schemas/content';
import type {
  CharacterDef,
  CurriculumEntry,
  DialogueGraph,
  DialogueNode,
  EnemyDef,
  ItemDef,
  RoomDef,
  SyntaxDef,
  TechniqueDef,
} from '../types/content';
import { characters } from './characters';
import { curriculum } from './curriculum';
import { dialogues } from './dialogue';
import { enemies } from './enemies';
import { items } from './items';
import { rooms } from './rooms';
import { syntaxFragments } from './syntax';
import { techniques } from './techniques';

function toById<T extends { id: string }>(entries: T[]): Record<string, T> {
  return Object.fromEntries(entries.map((entry) => [entry.id, entry]));
}

export const charactersById = toById(characters);
export const roomsById = toById(rooms);
export const dialoguesById = toById(dialogues);
export const enemiesById = toById(enemies);
export const techniquesById = toById(techniques);
export const syntaxById = toById(syntaxFragments);
export const itemsById = toById(items);

export {
  characters,
  curriculum,
  dialogues,
  enemies,
  items,
  rooms,
  syntaxFragments,
  techniques,
};

interface ParseResultLike {
  success: boolean;
  error?: { issues: { path: (string | number)[]; message: string }[] };
}

function collect(
  result: ParseResultLike,
  label: string,
  id: string,
  errors: string[],
): void {
  if (result.success || !result.error) return;
  for (const issue of result.error.issues) {
    errors.push(`${label} "${id}" ${issue.path.join('.')}: ${issue.message}`);
  }
}

function checkDuplicateIds(entries: { id: string }[], label: string, errors: string[]): void {
  const seen = new Set<string>();
  for (const entry of entries) {
    if (seen.has(entry.id)) errors.push(`${label}: id ganda "${entry.id}"`);
    seen.add(entry.id);
  }
}

function checkDialogueTarget(
  nodes: Record<string, DialogueNode>,
  target: string | undefined,
  graphId: string,
  errors: string[],
): void {
  if (target && !nodes[target]) {
    errors.push(`dialog "${graphId}": target simpul "${target}" tidak ditemukan`);
  }
}

function checkDialogueReachability(graph: DialogueGraph, errors: string[]): void {
  const visited = new Set<string>();
  const queue: string[] = [graph.start];
  let hasEnd = false;

  while (queue.length > 0) {
    const id = queue.shift()!;
    if (visited.has(id)) continue;
    visited.add(id);

    const node = graph.nodes[id];
    if (!node) continue;
    if (node.type === 'end') {
      hasEnd = true;
      continue;
    }
    if (node.type === 'line' && node.next) queue.push(node.next);
    if (node.type === 'choice') {
      for (const option of node.options) queue.push(option.next);
    }
    if (node.type === 'action' && node.next) queue.push(node.next);
  }

  if (!hasEnd) {
    errors.push(`dialog "${graph.id}": tidak ada simpul end yang dapat dicapai`);
  }
  for (const id of Object.keys(graph.nodes)) {
    if (!visited.has(id)) {
      errors.push(`dialog "${graph.id}": simpul "${id}" tidak terjangkau`);
    }
  }
}

/**
 * Validasi runtime + lint referensi silang. Dipanggil saat boot (dev) dan oleh
 * `npm run validate-content` / test.
 */
export function validateContent(): string[] {
  const errors: string[] = [];

  characters.forEach((entry: CharacterDef) => collect(characterSchema.safeParse(entry), 'karakter', entry.id, errors));
  rooms.forEach((entry: RoomDef) => collect(roomSchema.safeParse(entry), 'ruangan', entry.id, errors));
  dialogues.forEach((entry: DialogueGraph) =>
    collect(dialogueGraphSchema.safeParse(entry), 'dialog', entry.id, errors),
  );
  enemies.forEach((entry: EnemyDef) => collect(enemySchema.safeParse(entry), 'musuh', entry.id, errors));
  techniques.forEach((entry: TechniqueDef) =>
    collect(techniqueSchema.safeParse(entry), 'teknik', entry.id, errors),
  );
  syntaxFragments.forEach((entry: SyntaxDef) =>
    collect(syntaxSchema.safeParse(entry), 'syntax', entry.id, errors),
  );
  items.forEach((entry: ItemDef) => collect(itemSchema.safeParse(entry), 'item', entry.id, errors));
  curriculum.forEach((entry: CurriculumEntry) =>
    collect(curriculumEntrySchema.safeParse(entry), 'kurikulum', entry.slot, errors),
  );

  checkDuplicateIds(characters, 'karakter', errors);
  checkDuplicateIds(rooms, 'ruangan', errors);
  checkDuplicateIds(dialogues, 'dialog', errors);
  checkDuplicateIds(enemies, 'musuh', errors);
  checkDuplicateIds(techniques, 'teknik', errors);
  checkDuplicateIds(syntaxFragments, 'syntax', errors);
  checkDuplicateIds(items, 'item', errors);

  for (const room of rooms) {
    const hotspotIds = new Set<string>();
    for (const hotspot of room.hotspots) {
      if (hotspotIds.has(hotspot.id)) {
        errors.push(`ruangan "${room.id}": hotspot id ganda "${hotspot.id}"`);
      }
      hotspotIds.add(hotspot.id);

      if (hotspot.dialogueId && !dialoguesById[hotspot.dialogueId]) {
        errors.push(`ruangan "${room.id}": dialog "${hotspot.dialogueId}" tidak ditemukan`);
      }
      if (hotspot.action.kind === 'goto-room' && !roomsById[hotspot.action.roomId]) {
        errors.push(`ruangan "${room.id}": ruangan tujuan "${hotspot.action.roomId}" tidak ditemukan`);
      }
      if (hotspot.action.kind === 'start-dialogue' && !dialoguesById[hotspot.action.dialogueId]) {
        errors.push(`ruangan "${room.id}": dialog "${hotspot.action.dialogueId}" tidak ditemukan`);
      }
      if (hotspot.action.kind === 'start-battle' && !enemiesById[hotspot.action.enemyId]) {
        errors.push(`ruangan "${room.id}": musuh "${hotspot.action.enemyId}" tidak ditemukan`);
      }
    }
  }

  for (const graph of dialogues) {
    if (!graph.nodes[graph.start]) {
      errors.push(`dialog "${graph.id}": simpul awal "${graph.start}" tidak ditemukan`);
    }
    for (const node of Object.values(graph.nodes)) {
      if (node.type === 'line') {
        if (!charactersById[node.speaker]) {
          errors.push(`dialog "${graph.id}/${node.id}": speaker "${node.speaker}" tidak ditemukan`);
        }
        checkDialogueTarget(graph.nodes, node.next, graph.id, errors);
      }
      if (node.type === 'choice') {
        for (const option of node.options) {
          checkDialogueTarget(graph.nodes, option.next, graph.id, errors);
        }
      }
      if (node.type === 'action') {
        checkDialogueTarget(graph.nodes, node.next, graph.id, errors);
        if (node.action.kind === 'add-item' && !itemsById[node.action.itemId]) {
          errors.push(`dialog "${graph.id}/${node.id}": item "${node.action.itemId}" tidak ditemukan`);
        }
        if (node.action.kind === 'start-battle' && !enemiesById[node.action.enemyId]) {
          errors.push(`dialog "${graph.id}/${node.id}": musuh "${node.action.enemyId}" tidak ditemukan`);
        }
      }
    }

    checkDialogueReachability(graph, errors);
  }

  for (const enemy of enemies) {
    if (enemy.rewards.techniqueId && !techniquesById[enemy.rewards.techniqueId]) {
      errors.push(`musuh "${enemy.id}": teknik "${enemy.rewards.techniqueId}" tidak ditemukan`);
    }
    if (enemy.rewards.syntaxId && !syntaxById[enemy.rewards.syntaxId]) {
      errors.push(`musuh "${enemy.id}": syntax "${enemy.rewards.syntaxId}" tidak ditemukan`);
    }
    if (enemy.rewards.itemId && !itemsById[enemy.rewards.itemId]) {
      errors.push(`musuh "${enemy.id}": item "${enemy.rewards.itemId}" tidak ditemukan`);
    }
    if (enemy.defeatDialogueId && !dialoguesById[enemy.defeatDialogueId]) {
      errors.push(`musuh "${enemy.id}": dialog kekalahan "${enemy.defeatDialogueId}" tidak ditemukan`);
    }
    if (enemy.phases[0]?.atHpPercent !== 1) {
      errors.push(`musuh "${enemy.id}": fase pertama harus dimulai pada 100% HP`);
    }
  }

  return errors;
}
