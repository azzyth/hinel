/**
 * RNG stateless berbasis hash. Setiap pemanggilan memakai (seed, cursor)
 * sehingga pertempuran dapat diputar ulang persis dengan input yang sama.
 */
export function randomAt(seed: number, cursor: number): number {
  let h = (seed ^ Math.imul(cursor + 1, 0x9e3779b1)) >>> 0;
  h = Math.imul(h ^ (h >>> 16), 0x85ebca6b) >>> 0;
  h = Math.imul(h ^ (h >>> 13), 0xc2b2ae35) >>> 0;
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

export function hashString(value: string): number {
  let hash = 2166136261;
  for (let i = 0; i < value.length; i += 1) {
    hash ^= value.charCodeAt(i);
    hash = Math.imul(hash, 16777619);
  }
  return hash >>> 0;
}
