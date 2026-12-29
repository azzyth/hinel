import { useGameStore } from '../../state/store';

export function MenuScreen() {
  const close = useGameStore((state) => state.closeScene);
  const save = useGameStore((state) => state.saveGame);
  const load = useGameStore((state) => state.loadGame);
  const openGallery = useGameStore((state) => state.openGallery);
  const goToTitle = useGameStore((state) => state.goToTitle);
  const reset = useGameStore((state) => state.resetGame);
  const lastSavedAt = useGameStore((state) => state.lastSavedAt);

  return (
    <div className="overlay">
      <div className="panel menu-panel">
        <header className="panel-head">
          <h2>Menu</h2>
          <button className="btn" onClick={close}>
            Tutup
          </button>
        </header>
        <button className="btn btn-block" onClick={save}>
          Simpan
        </button>
        <button className="btn btn-block" onClick={load}>
          Muat Save
        </button>
        <button className="btn btn-block" onClick={openGallery}>
          Galeri Karakter
        </button>
        <button className="btn btn-block" onClick={goToTitle}>
          Kembali ke Judul
        </button>
        <button className="btn btn-block btn-danger" onClick={reset}>
          Hapus Save
        </button>
        <p className="muted small">
          {lastSavedAt
            ? `Terakhir disimpan: ${new Date(lastSavedAt).toLocaleString('id-ID')}`
            : 'Belum ada save pada sesi ini.'}
        </p>
      </div>
    </div>
  );
}
