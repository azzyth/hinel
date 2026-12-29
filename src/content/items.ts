import type { ItemDef } from '../types/content';

export const items: ItemDef[] = [
  {
    id: 'item-repair-kit',
    name: 'Perangkat Perbaikan',
    description: 'Memulihkan 25 HP automaton.',
    effect: { kind: 'heal', amount: 25 },
    price: 15,
  },
  {
    id: 'item-compute-cell',
    name: 'Sel Komputasi',
    description: 'Memulihkan 3 compute untuk satu pertempuran.',
    effect: { kind: 'compute', amount: 3 },
    price: 12,
  },
];
