import { useEffect, useState } from 'react';
import { charactersById, dialoguesById } from '../../content';
import { portraitFor } from '../../content/art';
import { evaluateCondition } from '../../engine/flags/evaluate';
import { useGameStore } from '../../state/store';

function Typewriter({ text }: { text: string }) {
  const [visible, setVisible] = useState(0);

  useEffect(() => {
    setVisible(0);
    const id = window.setInterval(() => {
      setVisible((value) => {
        if (value >= text.length) {
          window.clearInterval(id);
          return value;
        }
        return value + 2;
      });
    }, 16);
    return () => window.clearInterval(id);
  }, [text]);

  return <p className="dialogue-text">{text.slice(0, visible)}</p>;
}

export function DialogueBox() {
  const dialogue = useGameStore((state) => state.dialogue);
  const player = useGameStore((state) => state.player);
  const advance = useGameStore((state) => state.advanceDialogue);
  const choose = useGameStore((state) => state.chooseDialogueOption);

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Enter' || event.key === ' ') {
        event.preventDefault();
        advance();
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [advance]);

  if (!dialogue) return null;

  const graph = dialoguesById[dialogue.graphId];
  const node = graph?.nodes[dialogue.nodeId];
  if (!node) return null;

  if (node.type === 'line') {
    const character = charactersById[node.speaker];
    const speaker = character?.name ?? node.speaker;
    const portrait = portraitFor(node.speaker);
    const placeholder = character?.role === 'boss' ? '◈' : '?';

    return (
      <div className="dialogue-overlay">
        <div className="dialogue-box panel">
          <div className="dialogue-body">
            {portrait ? (
              <img className="dialogue-portrait" src={portrait} alt={speaker} />
            ) : (
              <div className="dialogue-portrait dialogue-portrait-empty" aria-hidden="true">
                {placeholder}
              </div>
            )}
            <div className="dialogue-content">
              <div className="dialogue-speaker">{speaker}</div>
              <Typewriter key={node.id} text={node.text} />
              <div className="dialogue-hint">Enter / spasi untuk lanjut</div>
            </div>
          </div>
        </div>
      </div>
    );
  }

  if (node.type === 'choice') {
    const context = { flags: player.flags, inventory: player.inventory };
    const portrait = portraitFor('mc');

    return (
      <div className="dialogue-overlay">
        <div className="dialogue-box panel">
          <div className="dialogue-body">
            {portrait && <img className="dialogue-portrait" src={portrait} alt="Hinel Danka" />}
            <div className="dialogue-content">
              <div className="dialogue-speaker">Pilihan</div>
              <p className="dialogue-text">{node.prompt}</p>
              <div className="dialogue-options">
                {node.options.map((option, index) => {
                  const available =
                    !option.condition || evaluateCondition(option.condition, context);
                  return (
                    <button
                      key={`${node.id}-${index}`}
                      className="btn"
                      disabled={!available}
                      onClick={() => choose(index)}
                    >
                      {option.label}
                    </button>
                  );
                })}
              </div>
            </div>
          </div>
        </div>
      </div>
    );
  }

  return null;
}
