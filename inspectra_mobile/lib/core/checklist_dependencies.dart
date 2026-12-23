import '../data/models/checklist_question.dart';

/// Проверить, соответствует ли ответ значению триггера зависимости.
///
/// Поддерживает значения `pass`, `fail`, `na` (любая причина Н/П) и
/// `na:<subtype>` для конкретной причины Н/П.
bool triggerMatches(String triggerStatus, DependencyAnswerValue answer) {
  if (triggerStatus == 'pass' ||
      triggerStatus == 'fail' ||
      triggerStatus == 'na') {
    return answer.status == triggerStatus;
  }
  if (triggerStatus.startsWith('na:')) {
    final subtype = triggerStatus.substring(3);
    return answer.status == 'na' && answer.naSubtype == subtype;
  }
  return false;
}

/// Значение ответа для пересчёта зависимостей.
class DependencyAnswerValue {
  const DependencyAnswerValue({
    required this.status,
    this.naSubtype,
    this.comment,
    this.isAuto = false,
  });

  final String status;
  final String? naSubtype;
  final String? comment;
  final bool isAuto;
}

/// Пересчитать автоответы по зависимостям пунктов.
///
/// - Прежние автоответы сбрасываются и вычисляются заново.
/// - При активном триггере зависимому выставляется автоответ (`isAuto: true`).
/// - Без активного триггера автоответ очищается.
/// - Цепочки обрабатываются до стабилизации.
Map<String, DependencyAnswerValue> computeAutoAnswers(
  List<ChecklistDependency> dependencies,
  Map<String, DependencyAnswerValue> answers,
) {
  final result = <String, DependencyAnswerValue>{};
  answers.forEach((itemId, answer) {
    if (answer.status.isEmpty) return;
    if (answer.isAuto) return;
    result[itemId] = DependencyAnswerValue(
      status: answer.status,
      naSubtype: answer.naSubtype,
      comment: answer.comment,
      isAuto: false,
    );
  });

  final nodeIds = <String>{};
  for (final dep in dependencies) {
    nodeIds.add(dep.triggerItemId);
    nodeIds.add(dep.dependentItemId);
  }
  final maxIterations = nodeIds.length + 1;

  for (var i = 0; i < maxIterations; i++) {
    var changed = false;
    for (final dep in dependencies) {
      final trigger = result[dep.triggerItemId];
      if (trigger == null || !triggerMatches(dep.triggerStatus, trigger)) {
        continue;
      }
      final desiredNa =
          dep.autoStatus == 'na' ? dep.autoNaSubtype : null;
      final desired = DependencyAnswerValue(
        status: dep.autoStatus,
        naSubtype: desiredNa,
        isAuto: true,
      );
      final current = result[dep.dependentItemId];
      final same = current != null &&
          current.status == desired.status &&
          current.naSubtype == desired.naSubtype &&
          current.isAuto &&
          current.comment == null;
      if (!same) {
        result[dep.dependentItemId] = desired;
        changed = true;
      }
    }
    if (!changed) break;
  }

  return result;
}
