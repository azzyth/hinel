import { useState } from 'react';
import { portraitFor } from '../../content/art';
import { hasSavedGame } from '../../engine/save/save';
import { useGameStore } from '../../state/store';

export function TitleScreen() {
  const newGame = useGameStore((state) => state.newGame);
  const loadGame = useGameStore((state) => state.loadGame);
  const [hasSave] = useState(() => hasSavedGame());
  const portrait = portraitFor('mc');

  return (
    <main className="screen title-screen">
      <div className="title-plate panel">
        <div className="title-hero">
          {portrait && <img className="title-portrait" src={portrait} alt="Hinel Danka" />}
          <div className="title-copy">
            <p className="eyebrow">Bab 1 · Beep Bop</p>
            <h1 className="game-title">HINEL</h1>
            <p className="title-sub">Highly Integrated Neural Explicit Life</p>
            <p className="title-note">
              Steampunk RPG tentang mengajari mesin untuk menggeneralisasi — dan tentang mental
              yang lelah.
            </p>
            <div className="title-actions">
              <button className="btn btn-primary" onClick={newGame}>
                Mulai Petualangan
              </button>
              <button className="btn" onClick={loadGame} disabled={!hasSave}>
                Muat Save
              </button>
            </div>
            <div className="title-meta">
              <span>Hinel Danka · HINEL-0</span>
              <span>Bab 1 playable</span>
            </div>
          </div>
        </div>
      </div>
    </main>
  );
}
