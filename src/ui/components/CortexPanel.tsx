import { syntaxById, techniquesById } from '../../content';
import { CORTEX_STATUS_LABEL } from '../../shared/labels';
import type { RobotState } from '../../types/game';
import { Gauge } from './Gauge';

function percent(value: number): string {
  return `${Math.round(value * 100)}%`;
}

export function CortexPanel({ robot }: { robot: RobotState }) {
  const { cortex } = robot;

  return (
    <section className="panel">
      <header className="panel-head">
        <h2>Korteks</h2>
        <span className={`badge badge-${cortex.status}`}>
          {CORTEX_STATUS_LABEL[cortex.status]}
        </span>
      </header>

      <Gauge
        label="Train accuracy"
        value={cortex.metrics.trainAccuracy}
        max={1}
        tone="brass"
        display={percent(cortex.metrics.trainAccuracy)}
      />
      <Gauge
        label="Validation accuracy"
        value={cortex.metrics.validationAccuracy}
        max={1}
        tone="teal"
        display={percent(cortex.metrics.validationAccuracy)}
      />

      <div className="metrics-grid">
        <div>
          <span>Precision</span>
          <strong>{percent(cortex.metrics.precision)}</strong>
        </div>
        <div>
          <span>Recall</span>
          <strong>{percent(cortex.metrics.recall)}</strong>
        </div>
        <div>
          <span>F1</span>
          <strong>{percent(cortex.metrics.f1)}</strong>
        </div>
      </div>

      <p className="muted small">
        epoch {cortex.epochsTrained} · gap {percent(cortex.metrics.generalizationGap)}
      </p>

      <div className="tag-section">
        <span className="tag-label">Hidden syntax</span>
        {robot.equippedSyntax.length === 0 ? (
          <p className="muted small">Belum ada.</p>
        ) : (
          <ul className="tag-list">
            {robot.equippedSyntax.map((id) => (
              <li key={id} className="tag">
                {syntaxById[id]?.name ?? id}
              </li>
            ))}
          </ul>
        )}
      </div>

      <div className="tag-section">
        <span className="tag-label">Teknik</span>
        {robot.unlockedTechniques.length === 0 ? (
          <p className="muted small">Belum ada.</p>
        ) : (
          <ul className="tag-list">
            {robot.unlockedTechniques.map((id) => (
              <li key={id} className="tag">
                {techniquesById[id]?.name ?? id}
              </li>
            ))}
          </ul>
        )}
      </div>
    </section>
  );
}
