import type { SyntaxDef } from '../types/content';

export const syntaxFragments: SyntaxDef[] = [
  {
    id: 'syntax-split-bersih',
    name: 'split_bersih()',
    description:
      'Hidden syntax dari Syntax: memisahkan data latih dan data validasi sebelum optimasi, menekan memorisasi.',
    effect: { regularizationBonus: 0.2 },
  },
  {
    id: 'syntax-keys-of-regression',
    name: 'keys_of_regression()',
    description:
      'Hidden syntax dari Shifter: mengunci laju belajar agar korteks tidak melompat dari pola ke pola.',
    effect: { learningRateBonus: -0.3 },
  },
  {
    id: 'syntax-early-stop',
    name: 'early_stop()',
    description: 'Hidden syntax cadangan: menghentikan latihan sebelum korteks menghafal derau.',
    effect: { learningRateBonus: -0.4 },
  },
];
