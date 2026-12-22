import type { ChecklistDependency } from '@/types/checklist';

export interface DependencyAnswerState {
  status: 'pass' | 'fail' | 'na' | null;
  na_subtype?: string | null;
  comment?: string | null;
  is_auto?: boolean;
}

export type DependencyAnswersMap = Record<string, DependencyAnswerState>;

/**
 * Пересчитать автоответы по зависимостям пунктов.
 *
 * - Прежние автоответы сбрасываются и вычисляются заново.
 * - Если триггер находится в ответе `trigger_status`, зависимому пункту
 *   выставляется автоответ (`is_auto: true`).
 * - Если триггер не активен, автоответ очищается (пункт остаётся без ответа).
 * - Цепочки обрабатываются до стабилизации.
 */
export function recomputeAutoAnswers<T extends DependencyAnswersMap>(
  dependencies: ChecklistDependency[],
  answers: T,
): T {
  const result: DependencyAnswersMap = {};

  for (const [itemId, answer] of Object.entries(answers)) {
    if (!answer || !answer.status) continue;
    if (answer.is_auto) continue;
    result[itemId] = {
      status: answer.status,
      na_subtype: answer.na_subtype ?? null,
      comment: answer.comment ?? null,
      is_auto: false,
    };
  }

  const nodeIds = new Set<string>();
  for (const dep of dependencies) {
    nodeIds.add(dep.trigger_item_id);
    nodeIds.add(dep.dependent_item_id);
  }
  const maxIterations = Math.max(nodeIds.size + 1, 1);

  for (let i = 0; i < maxIterations; i++) {
    let changed = false;
    for (const dep of dependencies) {
      const trigger = result[dep.trigger_item_id];
      if (!trigger || trigger.status !== dep.trigger_status) continue;
      const desiredNa =
        dep.auto_status === 'na' ? dep.auto_na_subtype ?? null : null;
      const current = result[dep.dependent_item_id];
      const same =
        current &&
        current.status === dep.auto_status &&
        (current.na_subtype ?? null) === desiredNa &&
        current.is_auto === true &&
        (current.comment ?? null) === null;
      if (!same) {
        result[dep.dependent_item_id] = {
          status: dep.auto_status,
          na_subtype: desiredNa,
          comment: null,
          is_auto: true,
        };
        changed = true;
      }
    }
    if (!changed) break;
  }

  return result as T;
}

/**
 * Проверить корректность зависимостей шаблона (пункты идентифицируются
 * клиентскими id). Возвращает текст ошибки или null.
 */
export function validateTemplateDependencies(
  dependencies: Array<{
    trigger_item_id: string;
    dependent_item_id: string;
    trigger_status: string;
    auto_status: string;
    auto_na_subtype?: string | null;
  }>,
): string | null {
  const seen = new Set<string>();
  const autoByDependent = new Map<string, string>();
  const edges = new Map<string, Set<string>>();
  const nodes = new Set<string>();

  for (const dep of dependencies) {
    if (!dep.trigger_item_id || !dep.dependent_item_id) {
      return 'У зависимости не выбран главный или зависимый пункт';
    }
    if (dep.trigger_item_id === dep.dependent_item_id) {
      return 'Пункт не может зависеть от самого себя';
    }
    if (!['pass', 'fail', 'na'].includes(dep.trigger_status)) {
      return 'Недопустимый ответ-триггер зависимости';
    }
    if (dep.auto_status === 'na') {
      if (!dep.auto_na_subtype) {
        return 'Для автоответа «Не применимо» укажите причину';
      }
    } else if (dep.auto_na_subtype) {
      return 'Причина Н/П допустима только для ответа «Не применимо»';
    }
    const key = `${dep.trigger_item_id}|${dep.dependent_item_id}|${dep.trigger_status}`;
    if (seen.has(key)) {
      return 'Дублирующаяся зависимость пунктов';
    }
    seen.add(key);

    const desired = `${dep.auto_status}:${dep.auto_status === 'na' ? dep.auto_na_subtype : ''}`;
    const prev = autoByDependent.get(dep.dependent_item_id);
    if (prev !== undefined && prev !== desired) {
      return 'Зависимый пункт имеет разные автоматические ответы';
    }
    autoByDependent.set(dep.dependent_item_id, desired);

    if (!edges.has(dep.trigger_item_id)) {
      edges.set(dep.trigger_item_id, new Set());
    }
    edges.get(dep.trigger_item_id)!.add(dep.dependent_item_id);
    nodes.add(dep.trigger_item_id);
    nodes.add(dep.dependent_item_id);
  }

  const state = new Map<string, number>();
  const hasCycle = (node: string): boolean => {
    state.set(node, 1);
    for (const next of edges.get(node) ?? []) {
      const s = state.get(next) ?? 0;
      if (s === 1) return true;
      if (s === 0 && hasCycle(next)) return true;
    }
    state.set(node, 2);
    return false;
  };
  for (const node of nodes) {
    if ((state.get(node) ?? 0) === 0 && hasCycle(node)) {
      return 'Обнаружена циклическая зависимость пунктов';
    }
  }

  return null;
}

export const AUTO_ANSWER_OPTIONS: Array<{
  value: string;
  label: string;
  auto_status: 'pass' | 'fail' | 'na';
  auto_na_subtype: 'not_required' | 'no_data' | 'cannot_check' | null;
}> = [
  { value: 'pass', label: 'Да', auto_status: 'pass', auto_na_subtype: null },
  { value: 'fail', label: 'Нет', auto_status: 'fail', auto_na_subtype: null },
  {
    value: 'na:not_required',
    label: 'Не применимо — Не требуется',
    auto_status: 'na',
    auto_na_subtype: 'not_required',
  },
  {
    value: 'na:no_data',
    label: 'Не применимо — Нет данных',
    auto_status: 'na',
    auto_na_subtype: 'no_data',
  },
  {
    value: 'na:cannot_check',
    label: 'Не применимо — Невозможно проверить',
    auto_status: 'na',
    auto_na_subtype: 'cannot_check',
  },
];

export function encodeAutoAnswer(
  status: 'pass' | 'fail' | 'na',
  subtype?: string | null,
): string {
  if (status === 'na') return `na:${subtype ?? ''}`;
  return status;
}

export function decodeAutoAnswer(value: string): {
  auto_status: 'pass' | 'fail' | 'na';
  auto_na_subtype: 'not_required' | 'no_data' | 'cannot_check' | null;
} {
  const option = AUTO_ANSWER_OPTIONS.find((o) => o.value === value);
  if (option) {
    return {
      auto_status: option.auto_status,
      auto_na_subtype: option.auto_na_subtype,
    };
  }
  return { auto_status: 'pass', auto_na_subtype: null };
}
