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

    test('na не входит в знаменатель: считается только pass и fail', () {
      // 3 pass, 1 fail, 5 na -> 3 / 4 = 75
      expect(calculateScore(3, 1), 75);
    });
  });
}
