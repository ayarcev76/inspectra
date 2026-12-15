import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/photo_rules.dart';

void main() {
  group('isPhotoRequiredForAnswer', () {
    test('фото_да=true, фото_нет=false: «Нет» не требует фото', () {
      expect(
        isPhotoRequiredForAnswer(
          status: 'fail',
          photoRequiredYes: true,
          photoRequiredNo: false,
        ),
        isFalse,
      );
      expect(
        isPhotoRequiredForAnswer(
          status: 'pass',
          photoRequiredYes: true,
          photoRequiredNo: false,
        ),
        isTrue,
      );
    });

    test('фото_нет=true: «Нет» требует фото, «Да» — нет', () {
      expect(
        isPhotoRequiredForAnswer(
          status: 'fail',
          photoRequiredYes: false,
          photoRequiredNo: true,
        ),
        isTrue,
      );
      expect(
        isPhotoRequiredForAnswer(
          status: 'pass',
          photoRequiredYes: false,
          photoRequiredNo: true,
        ),
        isFalse,
      );
    });

    test('без флагов и для Н/П фото не обязательно', () {
      expect(isPhotoRequiredForAnswer(status: 'fail'), isFalse);
      expect(isPhotoRequiredForAnswer(status: 'pass'), isFalse);
      expect(
        isPhotoRequiredForAnswer(
          status: 'na',
          photoRequiredYes: true,
          photoRequiredNo: true,
        ),
        isFalse,
      );
      expect(isPhotoRequiredForAnswer(status: null), isFalse);
    });
  });
}
