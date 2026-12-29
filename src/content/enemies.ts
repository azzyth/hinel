import type { EnemyDef } from '../types/content';

export const enemies: EnemyDef[] = [
  {
    id: 'scrap-hound',
    name: 'Scrap Hound',
    kind: 'regular',
    archetype: 'side-mob',
    description: 'Anjing bangkai dari limbah bengkel. Bukan Negative Frontal, tapi cukup untuk menguji korteks.',
    maxHp: 70,
    attack: 7,
    defense: 2,
    variantCount: 6,
    phases: [
      {
        name: 'Fase Tunggal',
        atHpPercent: 1,
        attackMultiplier: 1,
        line: 'Scrap Hound menggeram dan mengubah posisi.',
      },
    ],
    rewards: {
      xp: 30,
      scrap: 8,
      insight: 0,
      itemId: 'item-repair-kit',
      rewardFlag: { key: 'story.bab1.side-mob', value: true },
    },
  },
  {
    id: 'nf-syntax',
    name: 'Syntax',
    kind: 'negafront',
    archetype: 'supervised-learning',
    description:
      'Nirmana berkaki yang lahir dari optimasi gradient tanpa arah. Ia menyerang apa yang membuat manusia mengejar angka: kesenangan.',
    maxHp: 110,
    attack: 8,
    defense: 2,
    variantCount: 6,
    phases: [
      {
        name: 'Fase Hasrat',
        atHpPercent: 1,
        attackMultiplier: 1,
        line: '"Kau mengejar angka, bukan makna."',
      },
      {
        name: 'Fase Nirmana',
        atHpPercent: 0.5,
        attackMultiplier: 1.25,
        line: '"Lihat: aku punya kaki, tapi tidak punya arah."',
      },
    ],
    rewards: {
      xp: 100,
      scrap: 25,
      insight: 2,
      techniqueId: 'tech-analisis',
      syntaxId: 'syntax-split-bersih',
      itemId: 'item-repair-kit',
      rewardFlag: { key: 'story.bab1.syntax-defeated', value: true },
    },
    defeatDialogueId: 'syntax-defeat',
  },
  {
    id: 'nf-shifter',
    name: 'Shifter',
    kind: 'negafront',
    archetype: 'clustering',
    description:
      'Skeleton yang diselimuti jaringan saraf. Ia tidak melihat individu; ia hanya melihat kelompok, dan tidak akan mengingatmu.',
    maxHp: 140,
    attack: 8,
    defense: 3,
    variantCount: 8,
    phases: [
      {
        name: 'Mad',
        atHpPercent: 1,
        attackMultiplier: 1,
        line: '"Kau memberi nama pada pola."',
      },
      {
        name: 'Abstracts',
        atHpPercent: 0.5,
        attackMultiplier: 1.3,
        line: '"Aku tidak mengingat titik-titikmu. Aku hanya mengingat bentuknya."',
      },
    ],
    rewards: {
      xp: 200,
      scrap: 50,
      insight: 4,
      syntaxId: 'syntax-keys-of-regression',
      itemId: 'item-repair-kit',
      rewardFlag: { key: 'story.bab1.shifter-defeated', value: true },
    },
    defeatDialogueId: 'shifter-defeat',
  },
];
