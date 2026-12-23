"""Логика зависимостей пунктов чек-листа.

Содержит:
- валидацию описания зависимостей шаблона (самоссылки, дубли, циклы,
  корректность автоответа);
- чистый пересчёт автоответов (общий алгоритм для сервера; аналогичная
  реализация есть на клиентах).
"""
from typing import Any, Dict, Iterable, List


VALID_ANSWER_STATUSES = {"pass", "fail", "na"}
VALID_NA_SUBTYPES = {"not_required", "no_data", "cannot_check"}


def parse_trigger_status(value: str):
    """Разобрать триггер зависимости на (статус, причина Н/П).

    Поддерживает значения `pass`, `fail`, `na` (любая причина Н/П) и
    `na:<subtype>` для конкретной причины.
    """
    if value in ("pass", "fail"):
        return value, None
    if value == "na":
        return "na", None
    if isinstance(value, str) and value.startswith("na:"):
        subtype = value[3:]
        if subtype in VALID_NA_SUBTYPES:
            return "na", subtype
    return None, None


def _trigger_matches(trigger_status: str, answer: Dict[str, Any]) -> bool:
    status, na_subtype = parse_trigger_status(trigger_status)
    if status is None or answer.get("status") != status:
        return False
    if status == "na" and na_subtype is not None:
        return answer.get("na_subtype") == na_subtype
    return True


def _triggers_overlap(
    trigger_a: Any,
    status_a: str,
    trigger_b: Any,
    status_b: str,
) -> bool:
    """Могут ли два триггера сработать одновременно?

    Разные ответы на один и тот же главный вопрос взаимоисключающи, поэтому
    для них допустимы разные автоматические ответы зависимого пункта.
    Триггеры на разные вопросы или пересекающиеся причины Н/П
    (например, `na` и `na:no_data`) могут сработать одновременно.
    """
    if trigger_a != trigger_b:
        return True
    parsed_a = parse_trigger_status(status_a)
    parsed_b = parse_trigger_status(status_b)
    if parsed_a[0] != parsed_b[0]:
        return False
    if parsed_a[0] != "na":
        return True
    subtype_a, subtype_b = parsed_a[1], parsed_b[1]
    if subtype_a is None or subtype_b is None:
        return True
    return subtype_a == subtype_b


class DependencyValidationError(ValueError):
    """Некорректное описание зависимостей в шаблоне."""


def validate_dependencies(dependencies: Iterable[Dict[str, Any]]) -> None:
    """Проверить зависимости шаблона.

    Ожидаемые ключи каждого элемента: `trigger_item_id`, `dependent_item_id`,
    `trigger_status`, `auto_status`, `auto_na_subtype`. Идентификаторы могут
    быть UUID или строками — сравниваются на равенство.
    """
    deps: List[Dict[str, Any]] = []
    for raw in dependencies:
        dep = {
            "trigger_item_id": raw["trigger_item_id"],
            "dependent_item_id": raw["dependent_item_id"],
            "trigger_status": raw.get("trigger_status") or "fail",
            "auto_status": raw["auto_status"],
            "auto_na_subtype": raw.get("auto_na_subtype"),
        }
        deps.append(dep)

    seen_pairs = set()
    auto_rules_by_dependent: Dict[Any, List[tuple]] = {}
    edges: Dict[Any, set] = {}
    nodes = set()

    for dep in deps:
        trigger = dep["trigger_item_id"]
        dependent = dep["dependent_item_id"]
        trigger_status = dep["trigger_status"]
        auto_status = dep["auto_status"]
        auto_na = dep["auto_na_subtype"]

        if parse_trigger_status(trigger_status)[0] is None:
            raise DependencyValidationError(
                "Недопустимый ответ-триггер: %s" % trigger_status
            )
        if auto_status not in VALID_ANSWER_STATUSES:
            raise DependencyValidationError(
                "Недопустимый автоматический ответ: %s" % auto_status
            )
        if auto_status == "na":
            if auto_na not in VALID_NA_SUBTYPES:
                raise DependencyValidationError(
                    "Для автоответа «Не применимо» укажите причину"
                )
        elif auto_na is not None:
            raise DependencyValidationError(
                "Причина Н/П допустима только для ответа «Не применимо»"
            )
        if trigger == dependent:
            raise DependencyValidationError(
                "Пункт не может зависеть от самого себя"
            )

        pair_key = (trigger, dependent, trigger_status)
        if pair_key in seen_pairs:
            raise DependencyValidationError("Дублирующаяся зависимость пунктов")
        seen_pairs.add(pair_key)

        desired = (auto_status, auto_na if auto_status == "na" else None)
        rules = auto_rules_by_dependent.setdefault(dependent, [])
        for prev_trigger, prev_status, prev_desired in rules:
            if prev_desired != desired and _triggers_overlap(
                trigger, trigger_status, prev_trigger, prev_status
            ):
                raise DependencyValidationError(
                    "Зависимый пункт имеет разные автоматические ответы"
                )
        rules.append((trigger, trigger_status, desired))

        edges.setdefault(trigger, set()).add(dependent)
        nodes.add(trigger)
        nodes.add(dependent)

    # Циклы запрещены (в т.ч. цепочки, возвращающиеся к исходному пункту).
    color: Dict[Any, int] = {node: 0 for node in nodes}

    def has_cycle(node) -> bool:
        color[node] = 1
        for nxt in edges.get(node, ()):
            state = color.get(nxt, 0)
            if state == 1:
                return True
            if state == 0 and has_cycle(nxt):
                return True
        color[node] = 2
        return False

    for node in nodes:
        if color[node] == 0 and has_cycle(node):
            raise DependencyValidationError(
                "Обнаружена циклическая зависимость пунктов"
            )


def compute_auto_answers(
    dependencies: Iterable[Dict[str, Any]],
    answers: Dict[str, Dict[str, Any]],
) -> Dict[str, Dict[str, Any]]:
    """Пересчитать автоответы по зависимостям.

    `answers` — карта `item_id -> {status, na_subtype, comment, is_auto}`.
    Возвращает новую карту ответов:
    - все прежние автоответы сбрасываются и вычисляются заново;
    - для активных триггеров зависимым выставляется автоответ (`is_auto=True`);
    - если триггер не активен, автоответ не появляется (пункт остаётся без
      ответа; ручные ответы сохраняются);
    - цепочки обрабатываются до стабилизации (несколько проходов).
    """
    result: Dict[str, Dict[str, Any]] = {}
    for item_id, answer in answers.items():
        if not answer or not answer.get("status"):
            continue
        if answer.get("is_auto"):
            # Автоответы всегда пересчитываются с нуля.
            continue
        result[str(item_id)] = {
            "status": answer.get("status"),
            "na_subtype": answer.get("na_subtype"),
            "comment": answer.get("comment"),
            "is_auto": False,
        }

    dep_list = []
    for raw in dependencies:
        dep_list.append({
            "trigger_item_id": str(raw["trigger_item_id"]),
            "dependent_item_id": str(raw["dependent_item_id"]),
            "trigger_status": raw.get("trigger_status") or "fail",
            "auto_status": raw["auto_status"],
            "auto_na_subtype": raw.get("auto_na_subtype"),
        })

    node_ids = set()
    for dep in dep_list:
        node_ids.add(dep["trigger_item_id"])
        node_ids.add(dep["dependent_item_id"])
    max_iterations = max(len(node_ids) + 1, 1)

    for _ in range(max_iterations):
        changed = False
        for dep in dep_list:
            trigger_answer = result.get(dep["trigger_item_id"])
            if trigger_answer is not None and _trigger_matches(
                dep["trigger_status"], trigger_answer
            ):
                desired = {
                    "status": dep["auto_status"],
                    "na_subtype": (
                        dep["auto_na_subtype"]
                        if dep["auto_status"] == "na"
                        else None
                    ),
                    "comment": None,
                    "is_auto": True,
                }
                dependent_id = dep["dependent_item_id"]
                if result.get(dependent_id) != desired:
                    result[dependent_id] = desired
                    changed = True
        if not changed:
            break

    return result
