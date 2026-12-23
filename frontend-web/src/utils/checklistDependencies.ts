import type { ChecklistDependency } from '@/types/checklist';

export interface DependencyAnswerState {
  status: 'pass' | 'fail' | 'na' | null;
  na_subtype?: string | null;
  comment?: string | null;
  is_auto?: boolean;
}

export type DependencyAnswersMap = Record<string, DependencyAnswerState>;

export type AnswerStatus = 'pass' | 'fail' | 'na';
export type AnswerNaSubtype = 'not_required' | 'no_data' | 'cannot_check';

export const NA_SUBTYPES: AnswerNaSubtype[] = [
  'not_required',
  'no_data',
  'cannot_check',
];

export interface TriggerAnswerOption {
  value: string;
  label: string;
  status: AnswerStatus;
  na_subtype: AnswerNaSubtype | null;
}

/** Все варианты ответа, которые можно выбрать в качестве триггера зависимости. */
export const TRIGGER_ANSWER_OPTIONS: TriggerAnswerOption[] = [
  { value: 'pass', label: 'Да', status: 'pass', na_subtype: null },
  { value: 'fail', label: 'Нет', status: 'fail', na_subtype: null },
  {
    value: 'na:not_required',
    label: 'Не применимо — Не требуется',
    status: 'na',
    na_subtype: 'not_required',
  },
  {
    value: 'na:no_data',
    label: 'Не применимо — Нет данных',
    status: 'na',
    na_subtype: 'no_data',
  },
  {
    value: 'na:cannot_check',
    label: 'Не применимо — Невозможно проверить',
    status: 'na',
    na_subtype: 'cannot_check',
  },
];

/**
 * Разобрать значение триггера зависимости на статус и причину Н/П.
 * Поддерживает legacy-значение `na` (любая причина Н/П).
 */
export function parseTriggerStatus(value: string): {
  status: AnswerStatus;
  na_subtype: AnswerNaSubtype | null;
  valid: boolean;
} {
  if (value === 'pass' || value === 'fail') {
    return { status: value, na_subtype: null, valid: true };
  }
  if (value === 'na') {
    return { status: 'na', na_subtype: null, valid: true };
  }
  if (value.startsWith('na:')) {
    const subtype = value.slice(3) as AnswerNaSubtype;
    if (NA_SUBTYPES.includes(subtype)) {
      return { status: 'na', na_subtype: subtype, valid: true };
    }
  }
  return { status: 'fail', na_subtype: null, valid: false };
}

function triggerMatches(
  triggerStatus: string,
  answer: DependencyAnswerState,
): boolean {
  const parsed = parseTriggerStatus(triggerStatus);
  if (!parsed.valid || answer.status !== parsed.status) return false;
  if (parsed.status === 'na' && parsed.na_subtype) {
    return (answer.na_subtype ?? null) === parsed.na_subtype;
  }
  return true;
}

/**
 * Могут ли два триггера сработать одновременно?
 *
 * Разные ответы на один и тот же главный вопрос взаимоисключающи, поэтому
 * для них допустимы разные автоматические ответы зависимого пункта.
 * Триггеры на разные вопросы или пересекающиеся причины Н/П
 * (например, `na` и `na:no_data`) могут сработать одновременно.
 */
function triggersOverlap(
  a: { trigger_item_id: string; trigger_status: string },
  b: { trigger_item_id: string; trigger_status: string },
): boolean {
  if (a.trigger_item_id !== b.trigger_item_id) return true;
  const parsedA = parseTriggerStatus(a.trigger_status);
  const parsedB = parseTriggerStatus(b.trigger_status);
  if (parsedA.status !== parsedB.status) return false;
  if (parsedA.status !== 'na') return true;
  if (!parsedA.na_subtype || !parsedB.na_subtype) return true;
  return parsedA.na_subtype === parsedB.na_subtype;
}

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
      if (!trigger || !triggerMatches(dep.trigger_status, trigger)) continue;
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
  const autoRulesByDependent = new Map<
    string,
    Array<{
      trigger_item_id: string;
      trigger_status: string;
      desired: string;
    }>
  >();
  const edges = new Map<string, Set<string>>();
  const nodes = new Set<string>();

  for (const dep of dependencies) {
    if (!dep.trigger_item_id || !dep.dependent_item_id) {
      return 'У зависимости не выбран главный или зависимый пункт';
    }
    if (dep.trigger_item_id === dep.dependent_item_id) {
      return 'Пункт не может зависеть от самого себя';
    }
    if (!parseTriggerStatus(dep.trigger_status).valid) {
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

    const desired = `${dep.auto_status}:${dep.auto_status === 'na' ? dep.auto_na_subtype ?? '' : ''}`;
    const rules = autoRulesByDependent.get(dep.dependent_item_id) ?? [];
    for (const prev of rules) {
      if (
        prev.desired !== desired &&
        triggersOverlap(
          {
            trigger_item_id: dep.trigger_item_id,
            trigger_status: dep.trigger_status,
          },
          prev,
        )
      ) {
        return 'Зависимый пункт имеет разные автоматические ответы';
      }
    }
    rules.push({
      trigger_item_id: dep.trigger_item_id,
      trigger_status: dep.trigger_status,
      desired,
    });
    autoRulesByDependent.set(dep.dependent_item_id, rules);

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
