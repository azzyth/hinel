export interface CharacterArt {
  characterId: string;
  sheetUrl: string;
  portraitUrl: string;
  portrait32Url: string;
  note: string;
}

export const CORE_PALETTE = [
  '#FFD24A',
  '#C9A227',
  '#8C6A1E',
  '#B0623A',
  '#7A4A2E',
  '#2B2119',
  '#4A3B2E',
  '#E8E2D0',
  '#9AA0A6',
  '#3FBF9F',
  '#7A2E8E',
  '#4B1E5C',
  '#12081F',
  '#B03A2E',
];

export const CHARACTER_ART: CharacterArt[] = [
  {
    characterId: 'mc',
    sheetUrl: '/assets/character-sheets/hinel-danka.png',
    portraitUrl: '/assets/characters/hinel-danka-portrait.png',
    portrait32Url: '/assets/characters/hinel-danka-portrait-32.png',
    note: 'Portrait 32×32 · sprite 24×24 · palet 16 warna',
  },
  {
    characterId: 'automaton',
    sheetUrl: '/assets/character-sheets/hinel-0.png',
    portraitUrl: '/assets/characters/hinel-0-portrait.png',
    portrait32Url: '/assets/characters/hinel-0-portrait-32.png',
    note: 'Portrait 32×32 · sprite 24×24 · ekspresi 24×24',
  },
  {
    characterId: 'bob-the-slayer',
    sheetUrl: '/assets/character-sheets/bob-the-slayer.png',
    portraitUrl: '/assets/characters/bob-the-slayer-portrait.png',
    portrait32Url: '/assets/characters/bob-the-slayer-portrait-32.png',
    note: 'Portrait 32×32 · sprite 24×24 · palet 16 warna',
  },
];

export const characterArtById = Object.fromEntries(
  CHARACTER_ART.map((art) => [art.characterId, art]),
) as Record<string, CharacterArt>;

export function portraitFor(characterId: string): string | undefined {
  return characterArtById[characterId]?.portraitUrl;
}
