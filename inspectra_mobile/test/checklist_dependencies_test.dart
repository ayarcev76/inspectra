import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/checklist_dependencies.dart';
import 'package:inspectra_mobile/data/models/checklist_question.dart';

ChecklistDependency dep(
  String trigger,
  String dependent, {
  String triggerStatus = 'fail',
  String autoStatus = 'na',
  String? autoNaSubtype = 'no_data',
}) =>
    ChecklistDependency(
      triggerItemId: trigger,
      dependentItemId: dependent,
      triggerStatus: triggerStatus,
      autoStatus: autoStatus,
      autoNaSubtype: autoNaSubtype,
    );

void main() {
  test('ставит автоответ при срабатывании триггера и очищает при смене', () {
    final deps = [dep('a', 'b')];
    final applied = computeAutoAnswers(deps, const {
      'a': DependencyAnswerValue(status: 'fail', comment: 'x'),
    });
    expect(applied['b']?.status, 'na');
    expect(applied['b']?.naSubtype, 'no_data');
    expect(applied['b']?.isAuto, isTrue);

    final cleared = computeAutoAnswers(deps, const {
      'a': DependencyAnswerValue(status: 'pass'),
      'b': DependencyAnswerValue(
        status: 'na',
        naSubtype: 'no_data',
        isAuto: true,
      ),
    });
    expect(cleared['a']?.status, 'pass');
    expect(cleared.containsKey('b'), isFalse);
  });

  test('срабатывает на конкретную причину «Не применимо»', () {
    final deps = [dep('a', 'b', triggerStatus: 'na:no_data')];

    final other = computeAutoAnswers(deps, const {
      'a': DependencyAnswerValue(status: 'na', naSubtype: 'not_required'),
    });
    expect(other.containsKey('b'), isFalse);

    final same = computeAutoAnswers(deps, const {
      'a': DependencyAnswerValue(status: 'na', naSubtype: 'no_data'),
    });
    expect(same['b']?.status, 'na');
    expect(same['b']?.isAuto, isTrue);
  });

  test('поддерживает триггер «Да», цепочки и несколько триггеров', () {
    final deps = [
      dep('a', 'b',
          triggerStatus: 'pass',
          autoStatus: 'fail',
          autoNaSubtype: null),
      dep('b', 'c'),
      dep('d', 'c'),
    ];
    final result = computeAutoAnswers(deps, const {
      'a': DependencyAnswerValue(status: 'pass'),
    });
    expect(result['b']?.status, 'fail');
    expect(result['b']?.isAuto, isTrue);
    expect(result['c']?.status, 'na');
    expect(result['c']?.isAuto, isTrue);

    final multiple = computeAutoAnswers(deps, const {
      'a': DependencyAnswerValue(status: 'fail'),
      'd': DependencyAnswerValue(status: 'fail', comment: 'x'),
    });
    expect(multiple['c']?.status, 'na');
  });
}
