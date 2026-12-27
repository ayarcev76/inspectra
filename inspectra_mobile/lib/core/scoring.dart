// Единая формула оценки инспекции.
//
// Совпадает с backend (`src/core/scoring.py`) и веб-клиентом:
// - «Не применимо — Не требуется» и «Не применимо — Невозможно проверить»
//   считаются как «Да»;
// - «Не применимо — Нет данных» считается как «Нет» для оценки;
// - если в разделе чек-листа есть хотя бы один «Нет» (в том числе полученный
//   из «Не применимо — Нет данных»), все отвеченные вопросы раздела считаются
//   «Нет» для расчёта оценки.
//
// Нарушения считаются отдельно от оценки: только ответы «Нет» (status == 'fail').
// «Не применимо — Нет данных» в список нарушений и их счётчик не входит.
//
// score = pass / (pass + fail) * 100.

int calculateScore(int passed, int failed) {
  final scored = passed + failed;
  return scored > 0 ? ((passed / scored) * 100).round() : 0;
}

/// Привести ответ к 'pass'/'fail' для оценки или null, если он не учитывается.
String? effectiveOutcome(String? status, String? naSubtype) {
  if (status == 'pass') return 'pass';
  if (status == 'fail') return 'fail';
  if (status == 'na') {
    if (naSubtype == 'no_data') return 'fail';
    if (naSubtype == 'not_required' || naSubtype == 'cannot_check') {
      return 'pass';
    }
  }
  return null;
}

class ScoringOutcome {
  const ScoringOutcome({
    required this.passed,
    required this.failed,
    required this.violations,
    required this.score,
  });

  final int passed;
  final int failed;
  final int violations;
  final int score;
}

/// Посчитать итоги чек-листа с учётом правил Н/П и правила раздела.
///
/// [itemSection] сопоставляет `item_id` с `section_id`; если раздел для пункта
/// неизвестен, пункт считается отдельным разделом.
ScoringOutcome calculateChecklistOutcome({
  required Map<String, ({String? status, String? naSubtype})> answers,
  required Map<String, String> itemSection,
}) {
  final grouped = <String, List<String>>{};
  var violations = 0;

  answers.forEach((itemId, answer) {
    final outcome = effectiveOutcome(answer.status, answer.naSubtype);
    if (outcome == null) return;
    // Нарушение — только ответ «Нет»; «Н/П — Нет данных» влияет лишь на оценку.
    if (answer.status == 'fail') violations++;
    final sectionId = itemSection[itemId];
    final key = sectionId != null ? 'section:$sectionId' : 'item:$itemId';
    grouped.putIfAbsent(key, () => []).add(outcome);
  });

  var passed = 0;
  var failed = 0;
  for (final outcomes in grouped.values) {
    if (outcomes.contains('fail')) {
      failed += outcomes.length;
    } else {
      passed += outcomes.length;
    }
  }

  return ScoringOutcome(
    passed: passed,
    failed: failed,
    violations: violations,
    score: calculateScore(passed, failed),
  );
}
