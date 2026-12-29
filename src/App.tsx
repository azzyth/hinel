import { useGameStore } from './state/store';
import { DialogueBox } from './ui/components/DialogueBox';
import { NoticeBar } from './ui/components/NoticeBar';
import { BattleScreen } from './ui/screens/BattleScreen';
import { GalleryScreen } from './ui/screens/GalleryScreen';
import { MenuScreen } from './ui/screens/MenuScreen';
import { RoomScreen } from './ui/screens/RoomScreen';
import { TitleScreen } from './ui/screens/TitleScreen';

export function App() {
  const scenes = useGameStore((state) => state.scenes);
  const dialogue = useGameStore((state) => state.dialogue);
  const scene = scenes[scenes.length - 1];

  return (
    <div className="app-shell">
      <div className="app-atmosphere" />
      {scene?.kind === 'title' && <TitleScreen />}
      {scene?.kind === 'room' && <RoomScreen roomId={scene.roomId ?? 'workshop-hub'} />}
      {scene?.kind === 'battle' && <BattleScreen />}
      {scene?.kind === 'menu' && <MenuScreen />}
      {scene?.kind === 'gallery' && <GalleryScreen />}
      {dialogue && <DialogueBox />}
      <NoticeBar />
    </div>
  );
}
