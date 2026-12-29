import type { TechniqueDef } from '../types/content';

export const techniques: TechniqueDef[] = [
  {
    id: 'tech-analisis',
    name: 'Pengumpul Data Tabular',
    description:
      'Teknik dari Syntax: setiap pertempuran mengoleksi satu baris data dari pengalaman Hinel Danka. Validasi korteks meningkat.',
    effect: { kind: 'validation-bonus', amount: 0.06 },
  },
  {
    id: 'tech-kalibrasi',
    name: 'Teknik Kalibrasi',
    description: 'Teknik cadangan untuk bab berikutnya; belum diberikan oleh musuh mana pun.',
    effect: { kind: 'damage-bonus', amount: 2 },
  },
];
