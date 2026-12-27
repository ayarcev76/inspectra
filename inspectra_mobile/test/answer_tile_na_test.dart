import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/data/models/checklist_question.dart';
import 'package:inspectra_mobile/features/checklists/answer_tile.dart';

ChecklistQuestion _question() => ChecklistQuestion(
      itemId: 'q1',
      sectionName: 'Раздел',
      sectionOrder: 1,
      question: 'Вопрос',
      orderIndex: 0,
      itemNumber: '1.1',
      flags: ItemFlags(allowNa: true),
    );

void main() {
  testWidgets('кнопка «Не применимо» открывает список вариантов из кнопки',
      (tester) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnswerTile(
            question: _question(),
            state: AnswerState(),
            onStatusChanged: (_) {},
            onUndo: () {},
            onNaSubtypeChanged: (_) {},
            onNaSelected: (value) => selected = value,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Не применимо'));
    await tester.pumpAndSettle();

    expect(find.text('Не требуется'), findsOneWidget);
    expect(find.text('Нет данных'), findsOneWidget);
    expect(find.text('Невозможно проверить'), findsOneWidget);

    await tester.tap(find.text('Нет данных'));
    await tester.pumpAndSettle();

    expect(selected, 'no_data');
  });

  testWidgets('выбранная причина «Не применимо» остаётся видимой',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnswerTile(
            question: _question(),
            state: AnswerState(status: 'na', naSubtype: 'no_data'),
            onStatusChanged: (_) {},
            onUndo: () {},
            onNaSubtypeChanged: (_) {},
            onNaSelected: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Причина Н/П: Нет данных'), findsOneWidget);
    expect(find.text('Причина Н/П'), findsNothing);
  });
}
