"""Backfill inspection_checklists.checklist_id to a concrete template version.

Инспекции, созданные до версионирования, не фиксировали версию шаблона.
Проставляем ближайшую по времени версию того же типа, а если такой нет —
последнюю существующую версию типа.

Revision: 015_backfill_inspection_checklist_version
Down revision: 014_schema_reconciliation
"""
from alembic import op

revision = '015_backfill_inspection_checklist_version'
down_revision = '014_schema_reconciliation'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        UPDATE inspection_checklists ic
        SET checklist_id = COALESCE(
            (
                SELECT c.id
                FROM checklists c
                JOIN inspections i ON i.id = ic.inspection_id
                WHERE c.type_code = ic.checklist_type_code
                  AND c.created_at <= i.created_at
                ORDER BY c.version DESC
                LIMIT 1
            ),
            (
                SELECT c.id
                FROM checklists c
                WHERE c.type_code = ic.checklist_type_code
                ORDER BY c.version DESC
                LIMIT 1
            )
        )
        WHERE ic.checklist_id IS NULL
        """
    )


def downgrade() -> None:
    # Данные о том, какие строки были NULL, не сохраняются.
    pass
