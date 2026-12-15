import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inspectra_mobile/core/theme/app_theme.dart';
import 'package:inspectra_mobile/data/models/checklist_question.dart';
import 'package:inspectra_mobile/features/checklists/answer_tile.dart';

void main() {
  testWidgets('несколько AnswerTile в ExpansionTile/ListView', (tester) async {
    await tester.binding.setSurfaceSize(const Size(411, 891));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controllers = <String, TextEditingController>{};
    addTearDown(() {
      for (final c in controllers.values) {
        c.dispose();
      }
    });
    Widget tile(String id, String num, String text, {String? status, bool flags = false}) {
      if (status == 'fail') controllers[id] = TextEditingController();
      return AnswerTile(
        key: ValueKey(id),
        question: ChecklistQuestion(
          itemId: id, sectionName: 'Раздел', sectionOrder: 1,
          question: '$num. $text', orderIndex: 0, itemNumber: num,
          flags: ItemFlags(stopWork: flags, grossViolation: flags),
        ),
        state: AnswerState(status: status),
        controller: controllers[id],
        onCommentChanged: (v) {},
        onStatusChanged: (_) {}, onUndo: () {}, onNaSubtypeChanged: (_) {},
      );
    }
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: ListView(children: [
        Card(child: ExpansionTile(
          initiallyExpanded: true,
          title: const Text('Раздел'),
          children: [
            tile('q1', '2.1', 'Первый вопрос проверки с достаточно длинным текстом для переноса на несколько строк', status: 'pass'),
            tile('q2', '2.2', 'Работники, задействованные в ОР, прошли соответствующее обучение и аттестацию', status: 'fail', flags: true),
            tile('q3', '2.3', 'Третий вопрос проверки с длинным текстом', status: 'pass'),
            tile('q4', '2.4', 'Четвёртый вопрос', status: 'pass'),
          ],
        )),
      ])),
    ));
    final tfs = find.byType(TextField);
    expect(tfs, findsOneWidget);
    debugPrint('TextField size: ${tester.getSize(tfs)}');
    expect(tester.getSize(tfs).height, lessThan(160));
  });
}
