import { describe, expect, it } from 'vitest';
import { calculateChecklistStats, effectiveOutcome } from '@/utils/score';

describe('score utils — нарушения и оценка', () => {
  it('«Не применимо — Нет данных» считается как «Нет» в оценке, но не в нарушениях', () => {
    const stats = calculateChecklistStats(
      {
        a: { status: 'pass', na_subtype: null },
        b: { status: 'na', na_subtype: 'no_data' },
        c: { status: 'na', na_subtype: 'not_required' },
      },
      [
        { section_id: 's1', questions: [{ item_id: 'a' }] },
        { section_id: 's2', questions: [{ item_id: 'b' }] },
        { section_id: 's3', questions: [{ item_id: 'c' }] },
      ],
    );

    expect(effectiveOutcome('na', 'no_data')).toBe('fail');
    expect(stats.passed).toBe(2);
    expect(stats.failed).toBe(1);
    expect(stats.score).toBe(67);
    expect(stats.violations).toBe(0);
  });

  it('ответ «Нет» увеличивает счётчик нарушений', () => {
    const stats = calculateChecklistStats(
      {
        a: { status: 'pass', na_subtype: null },
        b: { status: 'fail', na_subtype: null },
      },
      [
        { section_id: 's1', questions: [{ item_id: 'a' }] },
        { section_id: 's2', questions: [{ item_id: 'b' }] },
      ],
    );

    expect(stats.score).toBe(50);
    expect(stats.violations).toBe(1);
  });
});
