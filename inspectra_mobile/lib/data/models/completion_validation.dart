/// Результат локальной проверки полноты инспекции перед завершением.
class CompletionValidationResult {
  const CompletionValidationResult({
    this.missingAnswers = 0,
    this.missingComments = 0,
    this.missingPhotos = 0,
    this.details = const [],
  });

  final int missingAnswers;
  final int missingComments;
  final int missingPhotos;
  final List<String> details;

  bool get isComplete =>
      missingAnswers == 0 && missingComments == 0 && missingPhotos == 0;

  String get message {
    if (isComplete) return '';
    final lines = <String>[];
    if (missingAnswers > 0) {
      lines.add('Не все пункты заполнены: осталось $missingAnswers');
    }
    if (missingComments > 0) {
      lines.add('У $missingComments нарушений отсутствует комментарий');
    }
    if (missingPhotos > 0) {
      lines.add('Не приложены обязательные фото по $missingPhotos пунктам');
    }
    if (details.isNotEmpty) {
      lines.add('');
      lines.addAll(details);
    }
    return lines.join('\n');
  }
}
