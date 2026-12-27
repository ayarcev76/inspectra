import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/scoring.dart';

void main() {
  group('calculateScore (pass / (pass + fail))', () {
    test('нет ответов -> 0', () {
      expect(calculateScore(0, 0), 0);
    });

    test('все пройдены -> 100', () {
      expect(calculateScore(3, 0), 100);
    });

    test('все нарушены -> 0', () {
      expect(calculateScore(0, 2), 0);
    });

    test('половина -> 50', () {
      expect(calculateScore(1, 1), 50);
    });

    test('округление до целого', () {
      expect(calculateScore(2, 1), 67);
    });
  });

  group('effectiveOutcome', () {
    test('Не требуется и Невозможно проверить считаются как Да', () {
      expect(effectiveOutcome('na', 'not_required'), 'pass');
      expect(effectiveOutcome('na', 'cannot_check'), 'pass');
    });

    test('Нет данных считается как Нет', () {
      expect(effectiveOutcome('na', 'no_data'), 'fail');
    });

    test('Н/П без причины не учитывается', () {
      expect(effectiveOutcome('na', null), isNull);
    });
  });

  group('calculateChecklistOutcome', () {
    test('учитывает подтипы Н/П', () {
      final result = calculateChecklistOutcome(
        answers: {
          'a': (status: 'pass', naSubtype: null),
          'b': (status: 'na', naSubtype: 'not_required'),
          'c': (status: 'na', naSubtype: 'cannot_check'),
          'd': (status: 'na', naSubtype: 'no_data'),
        },
        itemSection: {
          'a': 's1',
          'b': 's2',
          'c': 's3',
          'd': 's4',
        },
      );
      expect(result.passed, 3);
      expect(result.failed, 1);
      // «Н/П — Нет данных» учитывается в оценке, но не является нарушением.
      expect(result.violations, 0);
      expect(result.score, 75);
    });

    test('ответ Нет в разделе обнуляет оценку всего раздела', () {
      final result = calculateChecklistOutcome(
        answers: {
          'a': (status: 'pass', naSubtype: null),
          'b': (status: 'pass', naSubtype: null),
          'c': (status: 'fail', naSubtype: null),
        },
        itemSection: {'a': 's1', 'b': 's1', 'c': 's1'},
      );
      expect(result.passed, 0);
      expect(result.failed, 3);
      expect(result.violations, 1);
      expect(result.score, 0);
    });

    test('Н/П — Нет данных запускает правило раздела', () {
      final result = calculateChecklistOutcome(
        answers: {
          'a': (status: 'pass', naSubtype: null),
          'b': (status: 'na', naSubtype: 'no_data'),
        },
        itemSection: {'a': 's1', 'b': 's1'},
      );
      expect(result.passed, 0);
      expect(result.failed, 2);
      expect(result.violations, 0);
      expect(result.score, 0);
    });
  });
}
