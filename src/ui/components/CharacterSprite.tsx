import { useEffect, useMemo, useState } from 'react';
import { charactersById } from '../../content';
import { DIRECTION_ROW, spriteArtById } from '../../content/sprites';
import type { SpriteDirection } from '../../content/sprites';

interface CharacterSpriteProps {
  characterId: string;
  direction?: SpriteDirection;
  scale?: number;
  playing?: boolean;
  className?: string;
}

const FRAME_COUNT = 4;
const FRAME_INTERVAL_MS = 140;

export function CharacterSprite({
  characterId,
  direction = 'bawah',
  scale = 1,
  playing = true,
  className = '',
}: CharacterSpriteProps) {
  const art = spriteArtById[characterId];
  const [frame, setFrame] = useState(0);
  const reduceMotion = useMemo(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return false;
    return window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  }, []);

  useEffect(() => {
    if (!art || !playing || reduceMotion) {
      setFrame(0);
      return undefined;
    }

    const id = window.setInterval(() => {
      setFrame((current) => (current + 1) % FRAME_COUNT);
    }, FRAME_INTERVAL_MS);

    return () => window.clearInterval(id);
  }, [art, playing, reduceMotion]);

  if (!art) return null;

  const row = DIRECTION_ROW[direction];
  const width = art.frameWidth * scale;
  const height = art.frameHeight * scale;
  const sheetWidth = art.frameWidth * art.columns * scale;
  const sheetHeight = art.frameHeight * art.rows * scale;
  const name = charactersById[characterId]?.name ?? characterId;

  return (
    <div
      className={`character-sprite ${className}`.trim()}
      role="img"
      aria-label={`${name} sprite`}
      style={{
        width,
        height,
        backgroundImage: `url(${art.sheetUrl})`,
        backgroundSize: `${sheetWidth}px ${sheetHeight}px`,
        backgroundPosition: `-${frame * width}px -${row * height}px`,
      }}
    />
  );
}
