import { itemsById, roomsById } from '../../content';
import { evaluateCondition } from '../../engine/flags/evaluate';
import { getCurriculumSlot } from '../../systems/curriculum/curriculum';
import { useGameStore } from '../../state/store';
import { CharacterSprite } from '../components/CharacterSprite';
import { CortexPanel } from '../components/CortexPanel';
import { Gauge } from '../components/Gauge';
import { StatusBar } from '../components/StatusBar';

export function RoomScreen({ roomId }: { roomId: string }) {
  const room = roomsById[roomId];
  const player = useGameStore((state) => state.player);
  const robot = useGameStore((state) => state.robot);
  const interact = useGameStore((state) => state.interactHotspot);
  const openMenu = useGameStore((state) => state.openMenu);
  const saveGame = useGameStore((state) => state.saveGame);
  const useItem = useGameStore((state) => state.useItem);
  const trainRobot = useGameStore((state) => state.trainRobot);
  const openRoom = useGameStore((state) => state.openRoom);

  if (!room) {
    return (
      <main className="screen">
        <p>Ruangan tidak ditemukan: {roomId}</p>
      </main>
    );
  }

  const context = { flags: player.flags, inventory: player.inventory };
  const hotspots = room.hotspots.filter(
    (hotspot) => !hotspot.condition || evaluateCondition(hotspot.condition, context),
  );
  const inventoryEntries = Object.entries(player.inventory).filter(([, count]) => count > 0);
  const slot = getCurriculumSlot(player.level, player.flags);

  return (
    <main className="screen">
      <header className="topbar">
        <div>
          <p className="eyebrow">HINEL · {room.background}</p>
          <h1>{room.name}</h1>
        </div>
        <div className="topbar-actions">
          <StatusBar />
          {roomId !== 'workshop-hub' && (
            <button className="btn" onClick={() => openRoom('workshop-hub')}>
              Bengkel
            </button>
          )}
          <button className="btn" onClick={saveGame}>
            Simpan
          </button>
          <button className="btn" onClick={openMenu}>
            Menu
          </button>
        </div>
      </header>

      <div className="room-layout">
        <section className={`room-stage room-${room.background}`}>
          <div className="room-grain" />
          {roomId === 'city-district' && (
            <div className="room-sprite room-sprite-bob" aria-hidden="true">
              <CharacterSprite characterId="bob-the-slayer" direction="bawah" scale={1.15} />
              <span className="room-sprite-label">Bob</span>
            </div>
          )}
          {hotspots.map((hotspot) => (
            <button
              key={hotspot.id}
              className="hotspot"
              style={{
                left: `${hotspot.x}%`,
                top: `${hotspot.y}%`,
                width: `${hotspot.w}%`,
                height: `${hotspot.h}%`,
              }}
              title={hotspot.description}
              onClick={() => interact(hotspot)}
            >
              <span>{hotspot.label}</span>
            </button>
          ))}
          <div className="room-caption">
            <span className="caption-slot">
              {slot.slot} · {slot.topic}
            </span>
            <p>{room.description}</p>
          </div>
        </section>

        <aside className="room-sidebar">
          <section className="panel">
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
            <button className="btn btn-block" onClick={trainRobot}>
              Latih Robot (sesi bengkel)
            </button>
          </section>

          <CortexPanel robot={robot} />

          <section className="panel">
            <header className="panel-head">
              <h2>Inventaris</h2>
            </header>
            {inventoryEntries.length === 0 ? (
              <p className="muted small">Kosong.</p>
            ) : (
              <ul className="inventory-list">
                {inventoryEntries.map(([id, count]) => (
                  <li key={id}>
                    <button className="link-btn" onClick={() => useItem(id)}>
                      {itemsById[id]?.name ?? id} ×{count}
                    </button>
                  </li>
                ))}
              </ul>
            )}
          </section>
        </aside>
      </div>
    </main>
  );
}
