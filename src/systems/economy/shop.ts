import { itemsById } from '../../content';
import type { GameState } from '../../types/game';

export interface ShopEntry {
  itemId: string;
  price: number;
}

export const SHOP_STOCK: ShopEntry[] = [
  { itemId: 'item-repair-kit', price: 15 },
  { itemId: 'item-compute-cell', price: 12 },
];

export function buyItem(state: GameState, itemId: string): GameState {
  const entry = SHOP_STOCK.find((item) => item.itemId === itemId);
  const definition = itemsById[itemId];
  if (!entry || !definition || state.player.scrap < entry.price) return state;

  return {
    ...state,
    player: {
      ...state.player,
      scrap: state.player.scrap - entry.price,
      inventory: {
        ...state.player.inventory,
        [itemId]: (state.player.inventory[itemId] ?? 0) + 1,
      },
    },
  };
}
