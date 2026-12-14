/**
 * Единая формула оценки инспекции (совпадает с backend `src/core/scoring.py`).
 *
 * score = pass / (pass + fail) * 100 — ответы «н/п» в знаменатель не входят.
 */
export function calculateScore(passed: number, failed: number): number {
  const scored = passed + failed;
  return scored > 0 ? Math.round((passed / scored) * 100) : 0;
}
