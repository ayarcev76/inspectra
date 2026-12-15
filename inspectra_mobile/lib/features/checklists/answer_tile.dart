import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/checklist_question.dart';

/// Локальное состояние ответа на пункт.
class AnswerState {
  AnswerState({this.status, this.naSubtype, this.comment, this.serverAnswerId});

  String? status; // pass | fail | na | null
  String? naSubtype;
  String? comment;

  /// ID ответа на сервере (появляется после сохранения/загрузки).
  String? serverAnswerId;

  bool get answered => status != null;

  Map<String, dynamic> toApiJson(String itemId) => {
        'checklist_item_id': itemId,
        'status': status,
        'na_subtype': naSubtype,
        'comment': comment,
      };
}

/// Карточка ответа на пункт чек-листа (аналог AnswerRow веб-интерфейса).
class AnswerTile extends StatelessWidget {
  const AnswerTile({
    super.key,
    required this.question,
    required this.state,
    required this.onStatusChanged,
    required this.onUndo,
    this.controller,
    this.onCommentChanged,
    required this.onNaSubtypeChanged,
    this.photoSection,
    this.readOnly = false,
    this.commentTouched = false,
  });

  final ChecklistQuestion question;
  final AnswerState state;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onUndo;

  /// Контроллер создаётся один раз в родителе и переиспользуется.
  final TextEditingController? controller;
  final ValueChanged<String>? onCommentChanged;

  final ValueChanged<String> onNaSubtypeChanged;
  final Widget? photoSection;

  /// Только просмотр (инспекция не «В работе»): ответы менять нельзя.
  final bool readOnly;

  /// Поле комментария уже было затронуто пользователем.
  final bool commentTouched;

  bool get _isFail => state.status == 'fail';
  bool get _isNa => state.status == 'na';
  bool get _commentInvalid =>
      _isFail && commentTouched && (state.comment == null || state.comment!.trim().isEmpty);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final flags = question.flags;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(
          color: _isFail
              ? theme.colorScheme.error.withValues(alpha: 0.4)
              : theme.colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${question.itemNumber != null ? '${question.itemNumber}. ' : ''}${question.question}',
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
          if (flags != null && _isFail && (flags.stopWork || flags.grossViolation)) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (flags.stopWork)
                  _warning(theme, '⚠ Ответ «Нет» требует остановки работ'),
                if (flags.grossViolation)
                  _warning(theme, '⚠ Грубое нарушение!'),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _answerButtons(context),
          if (_isFail) ...[
            const SizedBox(height: 10),
            if (readOnly)
              _readOnlyValue(
                theme,
                'Комментарий',
                (state.comment ?? '').isEmpty ? '—' : state.comment!,
              )
            else
              Column(
                key: ValueKey('comment_${question.itemId}'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: ValueKey('tf_${question.itemId}'),
                    controller: controller,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Комментарий к нарушению (обязательно)',
                      isDense: true,
                    ),
                    onChanged: onCommentChanged,
                  ),
                  if (_commentInvalid)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Комментарий обязателен',
                        style: TextStyle(
                          color: theme.colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
          ],
          if (_isNa && (flags?.allowNa ?? false)) ...[
            const SizedBox(height: 10),
            if (readOnly)
              _readOnlyValue(
                theme,
                'Причина Н/П',
                AppConstants.naSubtypeLabels[state.naSubtype] ?? '—',
              )
            else
              DropdownButtonFormField<String>(
                initialValue: state.naSubtype,
                decoration: const InputDecoration(
                  labelText: 'Причина Н/П',
                  isDense: true,
                ),
                items: AppConstants.naSubtypeLabels.entries
                    .map((e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ))
                    .toList(),
                onChanged: (v) => v == null ? null : onNaSubtypeChanged(v),
              ),
          ],
          if (photoSection != null) ...[
            const SizedBox(height: 10),
            photoSection!,
          ],
          if (question.timeEstimate != null) ...[
            const SizedBox(height: 8),
            Text(
              'Оценка: ${question.timeEstimate!.minutes} мин',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _warning(ThemeData theme, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
            color: theme.colorScheme.onErrorContainer, fontSize: 12),
      ),
    );
  }

  Widget _answerButtons(BuildContext context) {
    final flags = question.flags;
    final answered = state.answered;
    final locked = answered || readOnly;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _button(context, 'Да', const Color(0xFF2E7D32), state.status == 'pass',
            locked ? null : () => onStatusChanged('pass')),
        _button(context, 'Нет', const Color(0xFFC62828), state.status == 'fail',
            locked ? null : () => onStatusChanged('fail')),
        if (flags?.allowNa ?? false)
          _button(context, 'Не применимо', const Color(0xFF757575),
              state.status == 'na', locked ? null : () => onStatusChanged('na')),
        if (answered && !readOnly)
          TextButton.icon(
            onPressed: onUndo,
            icon: const Icon(Icons.close, size: 16),
            label: const Text('Отмена'),
          ),
      ],
    );
  }

  Widget _readOnlyValue(ThemeData theme, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        Text(value, style: theme.textTheme.bodyMedium),
      ],
    );
  }

  Widget _button(
    BuildContext context,
    String label,
    Color color,
    bool selected,
    VoidCallback? onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          border: Border.all(
            color: selected ? color : Theme.of(context).colorScheme.outline,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
