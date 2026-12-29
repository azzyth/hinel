import { dialoguesById } from '../content';
import { evaluateCondition } from '../engine/flags/evaluate';
import { startBattle } from '../systems/battle/battle';
import type { ConditionContext } from '../engine/flags/evaluate';
import type { DialogueAction, DialogueGraph, DialogueNode } from '../types/content';
import type { GameState } from '../types/game';

function contextOf(state: GameState): ConditionContext {
  return { flags: state.player.flags, inventory: state.player.inventory };
}

export function startDialogue(state: GameState, graphId: string): GameState {
  const graph = dialoguesById[graphId];
  if (!graph) return state;
  return resolveNode(state, graph, graph.start);
}

export function advanceDialogue(state: GameState): GameState {
  const current = state.dialogue;
  if (!current) return state;

  const graph = dialoguesById[current.graphId];
  const node = graph?.nodes[current.nodeId];
  if (!graph || !node) return { ...state, dialogue: null };

  if (node.type === 'line') {
    return node.next ? resolveNode(state, graph, node.next) : { ...state, dialogue: null };
  }
  if (node.type === 'end') return { ...state, dialogue: null };
  return state;
}

export function chooseDialogueOption(state: GameState, index: number): GameState {
  const current = state.dialogue;
  if (!current) return state;

  const graph = dialoguesById[current.graphId];
  const node = graph?.nodes[current.nodeId];
  if (!graph || !node || node.type !== 'choice') return state;

  const option = node.options[index];
  if (!option) return state;
  if (option.condition && !evaluateCondition(option.condition, contextOf(state))) return state;

  let next = state;
  if (option.setFlag) {
    next = applyDialogueAction(next, {
      kind: 'set-flag',
      key: option.setFlag.key,
      value: option.setFlag.value,
    });
  }

  return resolveNode(next, graph, option.next);
}

function applyDialogueAction(state: GameState, action: DialogueAction): GameState {
  switch (action.kind) {
    case 'set-flag':
      return {
        ...state,
        player: {
          ...state.player,
          flags: { ...state.player.flags, [action.key]: action.value },
        },
      };
    case 'add-item':
      return {
        ...state,
        player: {
          ...state.player,
          inventory: {
            ...state.player.inventory,
            [action.itemId]: (state.player.inventory[action.itemId] ?? 0) + action.count,
          },
        },
      };
    case 'add-scrap':
      return {
        ...state,
        player: { ...state.player, scrap: state.player.scrap + action.amount },
      };
    case 'heal-robot':
      return {
        ...state,
        robot: {
          ...state.robot,
          hp: Math.min(
            state.robot.frame.maxHp,
            state.robot.hp + Math.floor(state.robot.frame.maxHp * 0.5),
          ),
        },
      };
    case 'start-battle':
      return startBattle({ ...state, dialogue: null }, action.enemyId);
  }
}

function resolveNode(state: GameState, graph: DialogueGraph, nodeId: string): GameState {
  let currentId = nodeId;
  let next = state;

  for (let guard = 0; guard < 100; guard += 1) {
    const node: DialogueNode | undefined = graph.nodes[currentId];
    if (!node) return { ...next, dialogue: null };

    if (node.type === 'line' || node.type === 'choice') {
      return { ...next, dialogue: { graphId: graph.id, nodeId: node.id } };
    }
    if (node.type === 'end') return { ...next, dialogue: null };

    next = applyDialogueAction(next, node.action);
    if (node.action.kind === 'start-battle') return next;
    if (!node.next) return { ...next, dialogue: null };
    currentId = node.next;
  }

  return { ...next, dialogue: null };
}
