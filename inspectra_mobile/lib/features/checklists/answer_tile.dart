import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/checklist_question.dart';

/// Локальное состояние ответа на пункт.
class AnswerState {
  AnswerState({
    this.status,
    this.naSubtype,
    this.comment,
    this.serverAnswerId,
    this.isAuto = false,
  });

  String? status; // pass | fail | na | null
  String? naSubtype;
  String? comment;

  /// ID ответа на сервере (появляется после сохранения/загрузки).
  String? serverAnswerId;

  /// Ответ установлен автоматически по зависимости пунктов.
  bool isAuto;

  bool get answered => status != null;

  Map<String, dynamic> toApiJson(String itemId) => {
        'checklist_item_id': itemId,
        'status': status,
        'na_subtype': naSubtype,
        'comment': comment,
        'is_auto': isAuto,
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
    this.onNaSelected,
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

  /// Выбор причины «Не применимо» одним действием: устанавливает status='na'
  /// и причину. Если не задан, используется пара onStatusChanged/onNaSubtypeChanged.
  final ValueChanged<String>? onNaSelected;

  final ValueChanged<String> onNaSubtypeChanged;
  final Widget? photoSection;

  /// Только просмотр (инспекция не «В работе»): ответы менять нельзя.
  final bool readOnly;

  /// Поле комментария уже было затронуто пользователем.
  final bool commentTouched;

  bool get _isFail => state.status == 'fail';
  bool get _isNa => state.status == 'na';
  bool get _isAuto => state.isAuto;
  bool get _commentInvalid =>
      _isFail &&
      !_isAuto &&
      commentTouched &&
      (state.comment == null || state.comment!.trim().isEmpty);

  String get _autoAnswerLabel {
    if (state.status == 'pass') return 'Да';
    if (state.status == 'fail') return 'Нет';
    if (state.status == 'na') {
      return 'Не применимо — ${AppConstants.naSubtypeLabels[state.naSubtype] ?? '—'}';
    }
    return '—';
  }

  void _handleNaSelected(String subtype) {
    final onSelected = onNaSelected;
    if (onSelected != null) {
      onSelected(subtype);
    } else {
      onNaSubtypeChanged(subtype);
      onStatusChanged('na');
    }
  }

  /// Открывает список причин «Не применимо» прямо под нажатой кнопкой.
  Future<void> _showNaMenu(BuildContext buttonContext) async {
    final box = buttonContext.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(buttonContext).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset.zero, ancestor: overlay),
        box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    final selected = await showMenu<String>(
      context: buttonContext,
      position: position,
      items: AppConstants.naSubtypeLabels.entries.map((e) {
        final isSelected = state.naSubtype == e.key;
        return PopupMenuItem<String>(
          value: e.key,
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18,
                color: isSelected ? const Color(0xFF757575) : null,
              ),
              const SizedBox(width: 8),
              Flexible(child: Text(e.value)),
            ],
          ),
        );
      }).toList(),
    );
    if (selected != null) {
      _handleNaSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final flags = question.flags;
    final answered = state.answered;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isAuto
            ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6)
            : theme.colorScheme.surface,
        border: Border.all(
          color: _isAuto
              ? theme.colorScheme.outlineVariant
              : _isFail
                  ? theme.colorScheme.error.withValues(alpha: 0.4)
                  : theme.colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${question.itemNumber != null ? '${question.itemNumber}. ' : ''}${question.question}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
              height: 1.35,
              color: _isAuto ? theme.colorScheme.onSurfaceVariant : null,
            ),
          ),
          if (_isAuto) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 2,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  Text(
                    'Автоответ: $_autoAnswerLabel',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _answerButtons(context),
          if (answered && !readOnly && !_isAuto)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onUndo,
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Отмена'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          if (flags != null && _isFail && (flags.stopWork || flags.grossViolation)) ...[
            const SizedBox(height: 4),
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
          if (_isFail && !_isAuto) ...[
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
          if (_isNa && !_isAuto && state.naSubtype != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Причина Н/П: '
                    '${AppConstants.naSubtypeLabels[state.naSubtype] ?? '—'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (photoSection != null && !_isAuto) ...[
            const SizedBox(height: 10),
            photoSection!,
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
    final locked = state.answered || readOnly || _isAuto;
    final allowNa = (flags?.allowNa ?? false) || _isAuto;
    // Кнопки всегда занимают одну строку фиксированной высоты: выбор ответа
    // меняет только цвет, поэтому карточка не «прыгает» под пальцем.
    return SizedBox(
      height: 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _button(
              context,
              'Да',
              const Color(0xFF2E7D32),
              state.status == 'pass',
              locked ? null : () => onStatusChanged('pass'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _button(
              context,
              'Нет',
              const Color(0xFFC62828),
              state.status == 'fail',
              locked ? null : () => onStatusChanged('fail'),
            ),
          ),
          if (allowNa) ...[
            const SizedBox(width: 8),
            Expanded(
              child: Builder(
                builder: (buttonContext) {
                  final canChooseNa =
                      !readOnly && !_isAuto && (!state.answered || _isNa);
                  return _button(
                    context,
                    'Не применимо',
                    const Color(0xFF757575),
                    state.status == 'na',
                    canChooseNa ? () => _showNaMenu(buttonContext) : null,
                  );
                },
              ),
            ),
          ],
        ],
      ),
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            border: Border.all(
              color: selected ? color : Theme.of(context).colorScheme.outline,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                color: selected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
