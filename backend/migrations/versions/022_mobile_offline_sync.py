"""Mobile offline bootstrap/sync support: client UUIDs and tombstones.

Добавляет идемпотентные клиентские идентификаторы инспекций и чек-листов
(для офлайн-создания) и таблицу tombstone-меток удалений для delta-sync.

Revision: 022_mobile_offline_sync
Down revision: 021_widen_answer_client_id
"""
from alembic import op

revision = '022_mobile_offline_sync'
down_revision = '021_widen_answer_client_id'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        "ALTER TABLE inspections ADD COLUMN IF NOT EXISTS client_uuid VARCHAR(255)"
    )
    op.execute(
        "CREATE UNIQUE INDEX IF NOT EXISTS ix_inspections_client_uuid "
        "ON inspections (client_uuid) WHERE client_uuid IS NOT NULL"
    )
    op.execute(
        "ALTER TABLE inspection_checklists ADD COLUMN IF NOT EXISTS client_uuid VARCHAR(255)"
    )
    op.execute(
        "CREATE UNIQUE INDEX IF NOT EXISTS ix_inspection_checklists_client_uuid "
        "ON inspection_checklists (client_uuid) WHERE client_uuid IS NOT NULL"
    )
    op.execute(
        """
        CREATE TABLE IF NOT EXISTS sync_tombstones (
            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
            entity_type VARCHAR(32) NOT NULL,
            entity_id VARCHAR(255) NOT NULL,
            inspection_id UUID,
            enterprise_id UUID,
            payload_json TEXT,
            deleted_at TIMESTAMPTZ NOT NULL DEFAULT now()
        )
        """
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_sync_tombstones_entity_type "
        "ON sync_tombstones (entity_type)"
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_sync_tombstones_deleted_at "
        "ON sync_tombstones (deleted_at)"
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_sync_tombstones_inspection_id "
        "ON sync_tombstones (inspection_id)"
    )


def downgrade() -> None:
    op.execute("DROP TABLE IF EXISTS sync_tombstones")
    op.execute("DROP INDEX IF EXISTS ix_inspection_checklists_client_uuid")
    op.execute(
        "ALTER TABLE inspection_checklists DROP COLUMN IF EXISTS client_uuid"
    )
    op.execute("DROP INDEX IF EXISTS ix_inspections_client_uuid")
    op.execute("ALTER TABLE inspections DROP COLUMN IF EXISTS client_uuid")
