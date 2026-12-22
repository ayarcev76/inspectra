"""Разовый пересчёт оценок инспекций по новым правилам.

Правила совпадают с ``src/core/scoring.py``:
- «Не применимо — Не требуется» и «Не применимо — Невозможно проверить»
  считаются как «Да»;
- «Не применимо — Нет данных» считается как «Нет»;
- если в разделе чек-листа есть хотя бы один «Нет» (в том числе полученный
  из «Не применимо — Нет данных»), все отвеченные вопросы раздела считаются
  «Нет» для расчёта оценки.

Миграция идемпотентна: повторный запуск даёт тот же результат.

Revision: 029_recalculate_scores
Down revision: 028_na_cannot_check
"""
from collections import defaultdict

from alembic import op
from sqlalchemy import text

revision = '029_recalculate_scores'
down_revision = '028_na_cannot_check'
branch_labels = None
depends_on = None


def _effective_outcome(status, na_subtype):
    if status == 'pass':
        return 'pass'
    if status == 'fail':
        return 'fail'
    if status == 'na':
        if na_subtype == 'no_data':
            return 'fail'
        if na_subtype in ('not_required', 'cannot_check'):
            return 'pass'
    return None


def _calculate_score(passed: int, failed: int) -> int:
    denominator = passed + failed
    if denominator <= 0:
        return 0
    return round(passed / denominator * 100)


def upgrade() -> None:
    bind = op.get_bind()

    inspection_ids = [
        row[0] for row in bind.execute(text("SELECT id FROM inspections")).all()
    ]
    if not inspection_ids:
        return

    ic_rows = bind.execute(
        text(
            "SELECT id, inspection_id, checklist_id, checklist_type_code "
            "FROM inspection_checklists"
        )
    ).all()

    latest_template_by_type = {}
    for template_id, type_code, version in bind.execute(
        text("SELECT id, type_code, version FROM checklists")
    ).all():
        current = latest_template_by_type.get(type_code)
        if current is None or (version or 0) > current[1]:
            latest_template_by_type[type_code] = (template_id, version or 0)

    template_for_ic = {}
    ic_to_inspection = {}
    for ic_id, inspection_id, checklist_id, type_code in ic_rows:
        ic_to_inspection[ic_id] = inspection_id
        template_id = checklist_id
        if template_id is None:
            latest = latest_template_by_type.get(type_code)
            template_id = latest[0] if latest else None
        template_for_ic[ic_id] = template_id

    item_section = defaultdict(dict)
    for template_id, item_id, section_id in bind.execute(
        text(
            "SELECT c.id, ci.id, cs.id "
            "FROM checklist_items ci "
            "JOIN checklist_sections cs ON cs.id = ci.section_id "
            "JOIN checklists c ON c.id = cs.checklist_id"
        )
    ).all():
        item_section[template_id][item_id] = section_id

    answers = bind.execute(
        text(
            "SELECT inspection_checklist_id, checklist_item_id, status, na_subtype "
            "FROM inspection_item_answers"
        )
    ).all()

    outcomes_by_inspection = defaultdict(lambda: defaultdict(list))
    violations_by_inspection = defaultdict(int)

    for ic_id, item_id, status, na_subtype in answers:
        inspection_id = ic_to_inspection.get(ic_id)
        if inspection_id is None:
            continue
        outcome = _effective_outcome(status, na_subtype)
        if outcome is None:
            continue
        if outcome == 'fail':
            violations_by_inspection[inspection_id] += 1
        template_id = template_for_ic.get(ic_id)
        section_id = item_section.get(template_id, {}).get(item_id)
        key = (ic_id, section_id) if section_id is not None else (ic_id, 'item', item_id)
        outcomes_by_inspection[inspection_id][key].append(outcome)

    for inspection_id in inspection_ids:
        passed = 0
        failed = 0
        for outcomes in outcomes_by_inspection.get(inspection_id, {}).values():
            if 'fail' in outcomes:
                failed += len(outcomes)
            else:
                passed += len(outcomes)
        bind.execute(
            text(
                "UPDATE inspections "
                "SET score = :score, violations_count = :violations "
                "WHERE id = :inspection_id"
            ),
            {
                "score": _calculate_score(passed, failed),
                "violations": violations_by_inspection.get(inspection_id, 0),
                "inspection_id": inspection_id,
            },
        )


def downgrade() -> None:
    # Пересчёт оценок необратим: прежние значения не сохраняются.
    pass
