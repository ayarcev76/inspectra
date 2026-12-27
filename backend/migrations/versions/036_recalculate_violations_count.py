"""Пересчёт violations_count: только ответы «Нет» (fail).

«Не применимо — Нет данных» по-прежнему учитывается в расчёте оценки
(score) как «Нет», но не является нарушением и не входит в violations_count.

Revision: 036_recalculate_violations_count
Down revision: 035_user_notifications
"""
from alembic import op

revision = '036_recalculate_violations_count'
down_revision = '035_user_notifications'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        UPDATE inspections AS i
        SET violations_count = COALESCE((
            SELECT count(*)
            FROM inspection_item_answers AS a
            JOIN inspection_checklists AS ic
              ON a.inspection_checklist_id = ic.id
            WHERE ic.inspection_id = i.id
              AND a.status = 'fail'
        ), 0)
        """
    )


def downgrade() -> None:
    # Пересчёт отражает новую бизнес-логику (нарушение — только ответ «Нет»);
    # восстанавливать прежние ошибочные значения при откате не нужно.
    pass
