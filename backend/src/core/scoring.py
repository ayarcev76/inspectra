"""Единая формула оценки инспекции.

Правила оценки:
- Ответы «Не применимо — Не требуется» и «Не применимо — Невозможно проверить»
  считаются как «Да».
- Ответ «Не применимо — Нет данных» считается как «Нет».
- Если в разделе чек-листа есть хотя бы один «Нет» (в том числе полученный из
  «Не применимо — Нет данных»), то все отвеченные вопросы этого раздела
  считаются «Нет» для расчёта оценки.

Правила нарушений (отдельно от оценки):
- Нарушение — это только ответ «Нет». «Не применимо — Нет данных» участвует в
  расчёте оценки как «Нет», но нарушением не считается и не выводится в списки
  нарушений и отчёты.

score = pass / (pass + fail) * 100.
"""
from typing import Any, Dict, Iterable, Optional, Tuple


NA_PASS_SUBTYPES = {"not_required", "cannot_check"}
NA_FAIL_SUBTYPES = {"no_data"}


def effective_outcome(status: Optional[str], na_subtype: Optional[str]) -> Optional[str]:
    """Привести ответ к «pass»/«fail» для оценки или None, если он не учитывается."""
    if status == "pass":
        return "pass"
    if status == "fail":
        return "fail"
    if status == "na":
        if na_subtype in NA_PASS_SUBTYPES:
            return "pass"
        if na_subtype in NA_FAIL_SUBTYPES:
            return "fail"
    return None


def count_outcomes(
    answers: Iterable[Any],
    item_section: Dict[Any, Any],
) -> Tuple[int, int]:
    """Посчитать (passed, failed) с учётом правил Н/П и правила раздела.

    ``item_section`` сопоставляет ``checklist_item_id`` с идентификатором
    раздела шаблона. Если для пункта раздел неизвестен, он считается отдельным
    разделом (без влияния на другие вопросы).
    """
    sections: Dict[Any, list[str]] = {}
    for idx, answer in enumerate(answers):
        outcome = effective_outcome(
            getattr(answer, "status", None),
            getattr(answer, "na_subtype", None),
        )
        if outcome is None:
            continue
        item_id = getattr(answer, "checklist_item_id", None)
        section_id = item_section.get(item_id) if item_id is not None else None
        key = (
            ("section", str(section_id))
            if section_id is not None
            else ("item", str(item_id), idx)
        )
        sections.setdefault(key, []).append(outcome)

    passed = 0
    failed = 0
    for outcomes in sections.values():
        if "fail" in outcomes:
            failed += len(outcomes)
        else:
            passed += len(outcomes)
    return passed, failed


def is_violation_status(status: Optional[str]) -> bool:
    """Является ли статус ответа нарушением: только «Нет» (``fail``)."""
    return status == "fail"


def is_violation(answer: Any) -> bool:
    """Является ли ответ нарушением.

    Нарушение — только ответ «Нет» (``status == "fail"``). «Не применимо —
    Нет данных» для оценки считается как «Нет», но нарушением не является.
    """
    return is_violation_status(getattr(answer, "status", None))


def count_violations(answers: Iterable[Any]) -> int:
    """Количество нарушений: только ответы «Нет» (без «Не применимо — Нет данных»)."""
    return sum(1 for answer in answers if is_violation(answer))


def calculate_score(passed: int, failed: int) -> int:
    denominator = passed + failed
    if denominator <= 0:
        return 0
    return round(passed / denominator * 100)
