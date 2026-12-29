import { useEffect, useState } from 'react';
import { charactersById } from '../../content';
import { CHARACTER_ART, CORE_PALETTE } from '../../content/art';
import type { CharacterArt } from '../../content/art';
import { useGameStore } from '../../state/store';
import { CharacterSprite } from '../components/CharacterSprite';

const ROLE_LABEL: Record<string, string> = {
  mc: 'Main character',
  automaton: 'Automaton',
  npc: 'NPC',
  boss: 'Boss',
};

export function GalleryScreen() {
  const close = useGameStore((state) => state.closeScene);
  const [selected, setSelected] = useState<CharacterArt | null>(null);

  useEffect(() => {
    if (!selected) return undefined;
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setSelected(null);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [selected]);

  return (
    <main className="screen gallery-screen">
      <header className="topbar">
        <div>
          <p className="eyebrow">Arsip visual · 8-bit</p>
          <h1>Galeri Karakter</h1>
        </div>
        <div className="topbar-actions">
          <button className="btn" onClick={close}>
            Tutup
          </button>
        </div>
      </header>

      <p className="gallery-intro">
        Character sheet canon Bab 1. Potret diekstrak dari sheet asli; klik preview untuk membuka
        sheet penuh.
      </p>

      <div className="palette-strip" aria-label="Palet inti">
        {CORE_PALETTE.map((hex) => (
          <span key={hex} className="palette-chip" style={{ background: hex }} title={hex} />
        ))}
        <span className="palette-label">Palet inti · {CORE_PALETTE.length} warna</span>
      </div>

      <section className="panel sprite-showcase">
        <header className="panel-head">
          <h2>Sprite Bergerak</h2>
          <span className="badge">walk loop · hadap bawah</span>
        </header>
        <div className="sprite-stage">
          <figure className="sprite-figure">
            <CharacterSprite characterId="mc" direction="bawah" scale={1.4} />
            <figcaption>Hinel Danka</figcaption>
          </figure>
          <figure className="sprite-figure">
            <CharacterSprite characterId="automaton" direction="bawah" scale={1.4} />
            <figcaption>HINEL-0</figcaption>
          </figure>
        </div>
        <p className="muted small">
          Hinel di atas HINEL-0. Frame diambil dari baris BAWAH; arah ATAS/KIRI/KANAN tersedia di
          sheet.
        </p>
      </section>

      <div className="gallery-grid">
        {CHARACTER_ART.map((art) => {
          const character = charactersById[art.characterId];
          if (!character) return null;
          const role = ROLE_LABEL[character.role] ?? character.role;

          return (
            <article key={art.characterId} className="panel gallery-card">
              <header className="gallery-card-head">
                <img className="gallery-portrait" src={art.portraitUrl} alt={character.name} />
                <div className="gallery-card-copy">
                  <p className="eyebrow">{role}</p>
                  <h2>{character.name}</h2>
                  <p className="muted small">{character.bio}</p>
                </div>
              </header>

              <button
                type="button"
                className="gallery-preview"
                onClick={() => setSelected(art)}
                title={`Buka sheet penuh ${character.name}`}
              >
                <img
                  className="gallery-sheet"
                  src={art.sheetUrl}
                  alt={`Character sheet ${character.name}`}
                  loading="lazy"
                />
                <span className="gallery-preview-hint">Buka sheet penuh</span>
              </button>

              <div className="gallery-sprite-row">
                <CharacterSprite characterId={art.characterId} direction="bawah" scale={0.55} />
                <p className="muted small">{art.note}</p>
              </div>
            </article>
          );
        })}
      </div>

      {selected && (
        <div
          className="lightbox"
          role="dialog"
          aria-modal="true"
          aria-label={`Character sheet ${
            charactersById[selected.characterId]?.name ?? selected.characterId
          }`}
          onClick={() => setSelected(null)}
        >
          <button
            type="button"
            className="btn lightbox-close"
            onClick={() => setSelected(null)}
          >
            Tutup
          </button>
          <img
            className="lightbox-image"
            src={selected.sheetUrl}
            alt={`Character sheet ${
              charactersById[selected.characterId]?.name ?? selected.characterId
            }`}
            onClick={(event) => event.stopPropagation()}
          />
        </div>
      )}
    </main>
  );
}
