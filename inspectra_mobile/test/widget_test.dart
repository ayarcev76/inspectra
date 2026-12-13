// Базовый smoke-тест проекта Inspectra Mobile.
//
// Полноценные тесты экранов добавляются по мере развития функциональности.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:inspectra_mobile/core/constants/app_constants.dart';

void main() {
  test('Человекочитаемые названия типов чек-листов доступны', () {
    expect(AppConstants.checklistTypeLabel('repair'), 'Ремонтное');
    expect(AppConstants.checklistTypeLabel('workspace'), 'Рабочее место');
    expect(AppConstants.checklistTypeLabel('unknown'), 'unknown');
  });

  test('Метка статуса инспекции доступна', () {
    expect(AppConstants.statusLabel('in_progress'), 'В работе');
    expect(AppConstants.scopeLabel('admin'), 'Администратор');
  });

  testWidgets('Базовый виджет отображается', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Inspectra'))),
    );
    expect(find.text('Inspectra'), findsOneWidget);
  });
}
