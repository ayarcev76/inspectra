/// Правила обязательности фото к пункту чек-листа.
///
/// Фото обязательно только если в шаблоне отмечен соответствующий флаг:
/// `photo_required_yes` — для ответа «Да» (`pass`),
/// `photo_required_no` — для ответа «Нет» (`fail`).
bool isPhotoRequiredForAnswer({
  required String? status,
  bool photoRequiredYes = false,
  bool photoRequiredNo = false,
}) {
  if (status == 'pass') return photoRequiredYes;
  if (status == 'fail') return photoRequiredNo;
  return false;
}
