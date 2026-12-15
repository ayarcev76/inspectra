import { describe, expect, it } from 'vitest';
import {
  recomputeAutoAnswers,
  validateTemplateDependencies,
  type DependencyAnswerState,
} from '@/utils/checklistDependencies';
import type { ChecklistDependency } from '@/types/checklist';

const computeAutoAnswers = (
  dependencies: ChecklistDependency[],
  answers: Record<string, DependencyAnswerState>,
): Record<string, DependencyAnswerState> =>
  recomputeAutoAnswers(dependencies, answers);

const dep = (
  trigger_item_id: string,
  dependent_item_id: string,
  overrides: Partial<ChecklistDependency> = {},
): ChecklistDependency => ({
  trigger_item_id,
  dependent_item_id,
  trigger_status: 'fail',
  auto_status: 'na',
  auto_na_subtype: 'no_data',
  ...overrides,
});

describe('recomputeAutoAnswers', () => {
  it('ставит автоответ при «Нет» и очищает его при смене ответа', () => {
    const deps = [dep('a', 'b')];
    const applied = computeAutoAnswers(deps, {
      a: { status: 'fail', comment: 'x', is_auto: false },
    });
    expect(applied.b).toEqual({
      status: 'na',
      na_subtype: 'no_data',
      comment: null,
      is_auto: true,
    });

    const cleared = computeAutoAnswers(deps, {
      a: { status: 'pass', comment: null, is_auto: false },
      b: { status: 'na', na_subtype: 'no_data', is_auto: true },
    });
    expect(cleared.b).toBeUndefined();
    expect(cleared.a.status).toBe('pass');
  });

  it('поддерживает цепочки и несколько триггеров (ИЛИ)', () => {
    const deps = [
      dep('a', 'b', { auto_status: 'fail', auto_na_subtype: null }),
      dep('b', 'c'),
      dep('d', 'c'),
    ];
    const result = computeAutoAnswers(deps, {
      a: { status: 'fail', comment: 'x', is_auto: false },
    });
    expect(result.b.status).toBe('fail');
    expect(result.b.is_auto).toBe(true);
    expect(result.c.status).toBe('na');
    expect(result.c.is_auto).toBe(true);

    const multiple = computeAutoAnswers(deps, {
      a: { status: 'pass', is_auto: false },
      d: { status: 'fail', comment: 'x', is_auto: false },
    });
    expect(multiple.c.status).toBe('na');
  });

  it('заменяет ручной ответ зависимого автоответом', () => {
    const deps = [dep('a', 'b')];
    const result = computeAutoAnswers(deps, {
      a: { status: 'fail', comment: 'x', is_auto: false },
      b: { status: 'pass', comment: null, is_auto: false },
    });
    expect(result.b.status).toBe('na');
    expect(result.b.is_auto).toBe(true);
  });
});

describe('validateTemplateDependencies', () => {
  it('отклоняет самоссылку, цикл и разные автоответы', () => {
    expect(
      validateTemplateDependencies([
        {
          trigger_item_id: 'a',
          dependent_item_id: 'a',
          trigger_status: 'fail',
          auto_status: 'na',
          auto_na_subtype: 'no_data',
        },
      ]),
    ).toContain('самого себя');

    expect(
      validateTemplateDependencies([
        {
          trigger_item_id: 'a',
          dependent_item_id: 'b',
          trigger_status: 'fail',
          auto_status: 'na',
          auto_na_subtype: 'no_data',
        },
        {
          trigger_item_id: 'b',
          dependent_item_id: 'a',
          trigger_status: 'fail',
          auto_status: 'na',
          auto_na_subtype: 'no_data',
        },
      ]),
    ).toContain('циклическая');

    expect(
      validateTemplateDependencies([
        {
          trigger_item_id: 'a',
          dependent_item_id: 'b',
          trigger_status: 'fail',
          auto_status: 'pass',
          auto_na_subtype: null,
        },
        {
          trigger_item_id: 'c',
          dependent_item_id: 'b',
          trigger_status: 'fail',
          auto_status: 'fail',
          auto_na_subtype: null,
        },
      ]),
    ).toContain('разные');
  });

  it('пропускает корректные зависимости', () => {
    expect(
      validateTemplateDependencies([
        {
          trigger_item_id: 'a',
          dependent_item_id: 'b',
          trigger_status: 'fail',
          auto_status: 'na',
          auto_na_subtype: 'no_data',
        },
        {
          trigger_item_id: 'b',
          dependent_item_id: 'c',
          trigger_status: 'fail',
          auto_status: 'pass',
          auto_na_subtype: null,
        },
      ]),
    ).toBeNull();
  });
});
