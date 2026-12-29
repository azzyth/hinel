import { describe, expect, it } from 'vitest';
import { validateContent } from '../../content';

describe('konten', () => {
  it('lolos skema dan lint referensi silang', () => {
    expect(validateContent()).toEqual([]);
  });
});
