"""Зависимости пунктов чек-листа и признак автоматического ответа.

Создаёт таблицу `checklist_item_dependencies` (зависимый пункт получает
автоответ при наступлении ответа-триггера на главный пункт) и колонку
`is_auto` в `inspection_item_answers`.

Revision: 023_item_dependencies
Down revision: 022_mobile_offline_sync
"""
from alembic import op

revision = '023_item_dependencies'
down_revision = '022_mobile_offline_sync'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        CREATE TABLE IF NOT EXISTS checklist_item_dependencies (
            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
            checklist_id UUID NOT NULL REFERENCES checklists(id) ON DELETE CASCADE,
            trigger_item_id UUID NOT NULL REFERENCES checklist_items(id) ON DELETE CASCADE,
            dependent_item_id UUID NOT NULL REFERENCES checklist_items(id) ON DELETE CASCADE,
            trigger_status VARCHAR(20) NOT NULL DEFAULT 'fail',
            auto_status VARCHAR(20) NOT NULL,
            auto_na_subtype VARCHAR(20),
            created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
            updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
            CONSTRAINT uq_checklist_item_dependencies_pair
                UNIQUE (trigger_item_id, dependent_item_id, trigger_status)
        )
        """
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_checklist_item_dependencies_checklist_id "
        "ON checklist_item_dependencies (checklist_id)"
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_checklist_item_dependencies_trigger_item_id "
        "ON checklist_item_dependencies (trigger_item_id)"
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_checklist_item_dependencies_dependent_item_id "
        "ON checklist_item_dependencies (dependent_item_id)"
    )
    op.execute(
        "ALTER TABLE inspection_item_answers "
        "ADD COLUMN IF NOT EXISTS is_auto BOOLEAN NOT NULL DEFAULT FALSE"
    )


def downgrade() -> None:
    op.execute(
        "ALTER TABLE inspection_item_answers DROP COLUMN IF EXISTS is_auto"
    )
    op.execute("DROP TABLE IF EXISTS checklist_item_dependencies")
