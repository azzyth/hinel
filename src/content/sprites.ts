export type SpriteDirection = 'atas' | 'bawah' | 'kiri' | 'kanan';

export interface CharacterSpriteArt {
  characterId: string;
  sheetUrl: string;
  frameWidth: number;
  frameHeight: number;
  columns: number;
  rows: number;
}

export const SPRITE_ART: CharacterSpriteArt[] = [
  {
    characterId: 'mc',
    sheetUrl: '/assets/sprites/hinel-danka-sprite-sheet.png',
    frameWidth: 100,
    frameHeight: 135,
    columns: 4,
    rows: 4,
  },
  {
    characterId: 'automaton',
    sheetUrl: '/assets/sprites/hinel-0-sprite-sheet.png',
    frameWidth: 100,
    frameHeight: 135,
    columns: 4,
    rows: 4,
  },
  {
    characterId: 'bob-the-slayer',
    sheetUrl: '/assets/sprites/bob-the-slayer-sprite-sheet.png',
    frameWidth: 100,
    frameHeight: 135,
    columns: 4,
    rows: 4,
  },
];

export const spriteArtById = Object.fromEntries(
  SPRITE_ART.map((art) => [art.characterId, art]),
) as Record<string, CharacterSpriteArt>;

export const DIRECTION_ROW: Record<SpriteDirection, number> = {
  atas: 0,
  bawah: 1,
  kiri: 2,
  kanan: 3,
};
