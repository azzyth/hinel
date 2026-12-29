import type { CortexStatus } from '../types/game';

export const CORTEX_STATUS_LABEL: Record<CortexStatus, string> = {
  untrained: 'belum dilatih',
  underfit: 'underfit',
  balanced: 'seimbang',
  overfit: 'overfitting',
};
