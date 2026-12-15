import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/data/models/checklist_question.dart';
import 'package:inspectra_mobile/features/checklists/answer_tile.dart';

void main() {
  testWidgets('карточка автоответа не сжимает длинный текст вопроса',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final question = ChecklistQuestion(
      itemId: 'q1',
      sectionName: 'Раздел',
      sectionOrder: 1,
      question:
          'Наряд-допуск согласован с пожарной охраной (при наличии) или службой, на которой лежит ответственность за пожарную безопасность',
      orderIndex: 0,
      itemNumber: '1.2',
      flags: ItemFlags(allowNa: false),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AnswerTile(
              question: question,
              state: AnswerState(
                status: 'na',
                naSubtype: 'no_data',
                isAuto: true,
              ),
              onStatusChanged: (_) {},
              onUndo: () {},
              onNaSubtypeChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      find.textContaining('Автоответ: Не применимо — Нет данных'),
      findsOneWidget,
    );
    final questionFinder = find.textContaining('Наряд-допуск');
    expect(questionFinder, findsOneWidget);
    expect(tester.getSize(questionFinder).width, greaterThan(250));
    // Дублирующий блок причины Н/П и пустой комментарий не показываются.
    expect(find.text('Причина Н/П'), findsNothing);
    expect(find.text('Комментарий'), findsNothing);
  });
}
