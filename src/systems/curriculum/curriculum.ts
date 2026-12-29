import { curriculum } from '../../content';
import type { CurriculumEntry } from '../../types/content';
import type { FlagValue } from '../../types/game';

/**
 * Slot kurikulum yang sedang relevan. Bab 1 ditentukan oleh flag cerita;
 * level dipakai sebagai fallback untuk bab-bab yang belum ditulis.
 */
export function getCurriculumSlot(
  level: number,
  flags: Record<string, FlagValue> = {},
): CurriculumEntry {
  if (flags['story.bab1.complete']) return curriculum[2] ?? curriculum[1];
  if (flags['story.bab1.intro-seen']) return curriculum[1] ?? curriculum[0];

  const index = Math.min(Math.max(level - 1, 0), curriculum.length - 1);
  return curriculum[index];
}
