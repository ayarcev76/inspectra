/**
 * Единая формула оценки инспекции (совпадает с backend `src/core/scoring.py`).
 *
 * Правила оценки:
 * - «Не применимо — Не требуется» и «Не применимо — Невозможно проверить»
 *   считаются как «Да».
 * - «Не применимо — Нет данных» считается как «Нет».
 * - Если в разделе чек-листа есть хотя бы один «Нет» (в том числе полученный
 *   из «Не применимо — Нет данных»), все отвеченные вопросы раздела считаются
 *   «Нет» для расчёта оценки.
 *
 * Правила нарушений (отдельно от оценки):
 * - Нарушение — только ответ «Нет» (status === 'fail'); «Не применимо — Нет
 *   данных» участвует в оценке как «Нет», но нарушением не считается.
 *
 * score = pass / (pass + fail) * 100.
 */

export const NA_PASS_SUBTYPES = ['not_required', 'cannot_check'];

export const NA_SUBTYPE_LABELS: Record<string, string> = {
  not_required: 'Не требуется',
  no_data: 'Нет данных',
  cannot_check: 'Невозможно проверить',
};

export function naSubtypeLabel(value?: string | null): string {
  if (!value) return '—';
  return NA_SUBTYPE_LABELS[value] ?? value;
}

export function effectiveOutcome(
  status: string | null | undefined,
  naSubtype?: string | null,
): 'pass' | 'fail' | null {
  if (status === 'pass') return 'pass';
  if (status === 'fail') return 'fail';
  if (status === 'na') {
    if (naSubtype === 'no_data') return 'fail';
    if (naSubtype === 'not_required' || naSubtype === 'cannot_check') return 'pass';
  }
  return null;
}

export interface ScoringAnswer {
  status: 'pass' | 'fail' | 'na' | null;
  na_subtype?: string | null;
}

export interface ScoringSection {
  section_id: string;
  questions: Array<{ item_id: string }>;
}

export interface ChecklistScoreStats {
  passed: number;
  failed: number;
  violations: number;
  score: number;
}

export function calculateChecklistStats(
  answers: Record<string, ScoringAnswer>,
  sections: ScoringSection[],
): ChecklistScoreStats {
  const itemSection = new Map<string, string>();
  for (const section of sections) {
    for (const q of section.questions) {
      itemSection.set(q.item_id, section.section_id);
    }
  }

  const grouped = new Map<string, Array<'pass' | 'fail'>>();
  let violations = 0;

  for (const [itemId, answer] of Object.entries(answers)) {
    if (!answer || answer.status == null) continue;
    const outcome = effectiveOutcome(answer.status, answer.na_subtype);
    if (!outcome) continue;
    // Нарушение — только ответ «Нет», без «Не применимо — Нет данных».
    if (answer.status === 'fail') violations += 1;
    const sectionId = itemSection.get(itemId);
    const key = sectionId ? `section:${sectionId}` : `item:${itemId}`;
    const list = grouped.get(key) ?? [];
    list.push(outcome);
    grouped.set(key, list);
  }

  let passed = 0;
  let failed = 0;
  for (const outcomes of grouped.values()) {
    if (outcomes.includes('fail')) {
      failed += outcomes.length;
    } else {
      passed += outcomes.length;
    }
  }

  return { passed, failed, violations, score: calculateScore(passed, failed) };
}

export function calculateScore(passed: number, failed: number): number {
  const scored = passed + failed;
  return scored > 0 ? Math.round((passed / scored) * 100) : 0;
}
