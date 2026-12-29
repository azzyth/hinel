interface GaugeProps {
  label: string;
  value: number;
  max: number;
  tone?: 'brass' | 'teal' | 'rust';
  display?: string;
}

export function Gauge({ label, value, max, tone = 'brass', display }: GaugeProps) {
  const ratio = max <= 0 ? 0 : Math.min(1, Math.max(0, value / max));
  return (
    <div className={`gauge gauge-${tone}`}>
      <div className="gauge-head">
        <span>{label}</span>
        <strong>{display ?? `${Math.round(ratio * 100)}%`}</strong>
      </div>
      <div className="gauge-track">
        <div className="gauge-fill" style={{ width: `${ratio * 100}%` }} />
      </div>
    </div>
  );
}
