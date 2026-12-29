import { useEffect, useRef } from 'react';
import { enemiesById, itemsById, techniquesById } from '../../content';
import {
  ANALYZE_COMPUTE_COST,
  TRAIN_COMPUTE_COST,
} from '../../systems/battle/battle';
import { useGameStore } from '../../state/store';
import { CortexPanel } from '../components/CortexPanel';
import { Gauge } from '../components/Gauge';

export function BattleScreen() {
  const battle = useGameStore((state) => state.battle);
  const robot = useGameStore((state) => state.robot);
  const player = useGameStore((state) => state.player);
  const act = useGameStore((state) => state.battleAction);
  const finish = useGameStore((state) => state.finishBattle);
  const logRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    logRef.current?.scrollTo({ top: logRef.current.scrollHeight, behavior: 'smooth' });
  }, [battle?.log.length]);

  if (!battle) return null;

  const enemy = enemiesById[battle.enemyId];
  if (!enemy) return null;

  const phase = enemy.phases[battle.enemyPhaseIndex] ?? enemy.phases[0];
  const active = battle.phase === 'player';
  const itemEntries = Object.entries(player.inventory).filter(([, count]) => count > 0);

  return (
    <main className="screen battle-screen">
      <header className="topbar">
        <div>
          <p className="eyebrow">Pertempuran · ronde {battle.round}</p>
          <h1>{enemy.name}</h1>
        </div>
        <div className="topbar-actions">
          <span className={`badge badge-${battle.phase}`}>{battle.phase}</span>
        </div>
      </header>

      <div className="battle-layout">
        <section className="panel enemy-panel">
          <div className="enemy-sigil">◈</div>
          <p className="muted small">{enemy.description}</p>
          <Gauge
            label="HP musuh"
            value={battle.enemyHp}
            max={enemy.maxHp}
            tone="rust"
            display={`${battle.enemyHp}/${enemy.maxHp}`}
          />
          <div className="stat-row">
            <span>Fase</span>
            <strong>{phase.name}</strong>
            <span>Varian</span>
            <strong>
              {battle.seenVariants} terlihat / {battle.unseenVariants} tak terlihat
            </strong>
          </div>
        </section>

        <section className="panel robot-panel">
          <header className="panel-head">
            <h2>{robot.name}</h2>
            <span className="badge">frame</span>
          </header>
          <Gauge
            label="HP"
            value={robot.hp}
            max={robot.frame.maxHp}
            tone="rust"
            display={`${robot.hp}/${robot.frame.maxHp}`}
          />
          <Gauge
            label="Compute"
            value={robot.compute}
            max={robot.frame.maxCompute}
            tone="teal"
            display={`${robot.compute}/${robot.frame.maxCompute}`}
          />
          <div className="stat-row">
            <span>Power</span>
            <strong>{robot.frame.power}</strong>
            <span>Armor</span>
            <strong>{robot.frame.armor}</strong>
          </div>
          {robot.unlockedTechniques.length > 0 && (
            <ul className="tag-list">
              {robot.unlockedTechniques.map((id) => (
                <li key={id} className="tag">
                  {techniquesById[id]?.name ?? id}
                </li>
              ))}
            </ul>
          )}
        </section>

        <aside className="battle-side">
          <CortexPanel robot={robot} />
        </aside>
      </div>

      <section className="panel battle-log" ref={logRef}>
        {battle.log.map((entry, index) => (
          <p key={index} className={`log-line log-${entry.tone}`}>
            <span className="log-round">{entry.round}</span>
            {entry.text}
          </p>
        ))}
      </section>

      {active ? (
        <section className="command-bar">
          <button className="btn btn-primary" onClick={() => act({ kind: 'attack' })}>
            Serang
          </button>
          <button className="btn" onClick={() => act({ kind: 'train' })}>
            Latih ({TRAIN_COMPUTE_COST} compute)
          </button>
          <button className="btn" onClick={() => act({ kind: 'analyze' })}>
            Analisis ({ANALYZE_COMPUTE_COST} compute)
          </button>
          <button className="btn" onClick={() => act({ kind: 'defend' })}>
            Bertahan
          </button>
          {itemEntries.map(([id, count]) => (
            <button
              key={id}
              className="btn"
              onClick={() => act({ kind: 'item', itemId: id })}
            >
              {itemsById[id]?.name ?? id} ×{count}
            </button>
          ))}
        </section>
      ) : (
        <section className="command-bar">
          <p className={`battle-result battle-result-${battle.phase}`}>
            {battle.phase === 'victory' ? 'Musuh hancur.' : 'Automaton tumbang.'}
          </p>
          <button className="btn btn-primary" onClick={finish}>
            Lanjutkan
          </button>
        </section>
      )}
    </main>
  );
}
