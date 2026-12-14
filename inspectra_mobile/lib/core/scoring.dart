/// Единая формула оценки инспекции.
///
/// Совпадает с backend (`src/core/scoring.py`) и веб-клиентом:
/// score = pass / (pass + fail) * 100, ответы «н/п» не учитываются.
int calculateScore(int passed, int failed) {
  final scored = passed + failed;
  return scored > 0 ? ((passed / scored) * 100).round() : 0;
}
