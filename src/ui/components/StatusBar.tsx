import { xpForNextLevel } from '../../systems/progression/progression';
import { useGameStore } from '../../state/store';

export function StatusBar() {
  const player = useGameStore((state) => state.player);

  return (
    <div className="status-bar">
      <span className="chip">LV {player.level}</span>
      <span className="chip">
        XP {player.xp}/{xpForNextLevel(player.level)}
      </span>
      <span className="chip">Scrap {player.scrap}</span>
      <span className="chip">Insight {player.insight}</span>
    </div>
  );
}
