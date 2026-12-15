import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/theme/app_theme.dart';
import 'package:inspectra_mobile/data/models/checklist_question.dart';
import 'package:inspectra_mobile/features/checklists/answer_tile.dart';

void main() {
  testWidgets(
      'раскрытие раздела с ответом «Нет» не ломает поле комментария',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(411, 891));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controllers = <String, TextEditingController>{};
    addTearDown(() {
      for (final c in controllers.values) {
        c.dispose();
      }
    });

    ChecklistQuestion q(String id, String num, String text) =>
        ChecklistQuestion(
          itemId: id,
          sectionName: 'Раздел',
          sectionOrder: 1,
          question: '$num. $text',
          orderIndex: 0,
          itemNumber: num,
          flags: ItemFlags(stopWork: true, grossViolation: true),
        );

    final answers = <String, AnswerState>{
      'q11': AnswerState(status: 'fail', comment: null),
      'q22': AnswerState(status: 'fail', comment: null),
      'q21': AnswerState(
        status: 'na',
        naSubtype: 'no_data',
        isAuto: true,
      ),
    };
    for (final e in answers.entries) {
      if (e.value.answered) {
        controllers[e.key] =
            TextEditingController(text: e.value.comment ?? '');
      }
    }

    Widget tile(String id, String num, String text) => AnswerTile(
          key: ValueKey(id),
          question: q(id, num, text),
          state: answers[id] ?? AnswerState(),
          controller: controllers[id],
          onCommentChanged: (v) {},
          onStatusChanged: (_) {},
          onUndo: () {},
          onNaSubtypeChanged: (_) {},
        );

    Widget section(String sectionId, String title, List<Widget> children,
            {bool expanded = false}) =>
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ExpansionTile(
            key: ValueKey(sectionId),
            initiallyExpanded: expanded,
            title: Text(title),
            subtitle: Text('${children.length} пунктов'),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: children,
          ),
        );

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 120),
          children: [
            section('s1', 'Документы', [
              tile(
                  'q11',
                  '1.1',
                  'На проведение работ оформлен наряд-допуск с указанием '
                      'мероприятий по подготовке и безопасному проведению работ'),
              tile('q12', '1.2',
                  'Наряд-допуск согласован с техническим руководителем'),
            ], expanded: true),
            section('s2', 'Работники', [
              tile(
                  'q21',
                  '2.1',
                  'Состав бригады исполнителей соответствует составу, '
                      'указанному в наряде-допуске'),
              tile(
                  'q22',
                  '2.2',
                  'Работники, задействованные в ОР, прошли соответствующее '
                      'обучение и аттестацию'),
            ]),
            section('s3', 'Время проведения работ', [
              tile('q31', '3.1',
                  'Время проведения работ соответствует наряду-допуску'),
            ]),
            section('s4', 'Рабочее место', [
              tile('q41', '4.1', 'Рабочее место очищено'),
            ]),
            section('s5', 'Баллоны', [
              tile('q51', '5.1', 'Баллоны осмотрены'),
            ]),
            section('s6', 'Оборудование', [
              tile('q61', '6.1', 'Оборудование проверено'),
            ]),
            section('s7', 'СИЗ', [
              tile('q71', '7.1', 'СИЗ выданы'),
            ]),
          ],
        ),
      ),
    ));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Работники'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final commentField = find.byKey(
      const ValueKey('tf_q22'),
    );
    expect(commentField, findsOneWidget);
    expect(
      find.textContaining('Failed assertion'),
      findsNothing,
    );
    await tester.enterText(commentField, 'Не прошли аттестацию');
    await tester.pump();
    expect(controllers['q22']!.text, 'Не прошли аттестацию');
  });
}
