import { useEffect } from 'react';
import { useGameStore } from '../../state/store';

export function NoticeBar() {
  const notice = useGameStore((state) => state.notice);
  const clear = useGameStore((state) => state.clearNotice);

  useEffect(() => {
    if (!notice) return undefined;
    const id = window.setTimeout(clear, 4200);
    return () => window.clearTimeout(id);
  }, [notice, clear]);

  if (!notice) return null;

  return (
    <div className="notice" role="status">
      {notice}
    </div>
  );
}
