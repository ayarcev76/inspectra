"""Подрядные организации и привязка инспекций к подрядчику.

Создаёт таблицу `contractor_organizations` и колонку
`contractor_organization_id` в `inspections`.

Revision: 024_contractor_organizations
Down revision: 023_item_dependencies
"""
from alembic import op

revision = '024_contractor_organizations'
down_revision = '023_item_dependencies'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        CREATE TABLE IF NOT EXISTS contractor_organizations (
            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
            name VARCHAR(255) NOT NULL,
            address TEXT,
            is_active BOOLEAN NOT NULL DEFAULT TRUE,
            created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
            updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
        )
        """
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_contractor_organizations_name "
        "ON contractor_organizations (name)"
    )
    op.execute(
        "ALTER TABLE inspections ADD COLUMN IF NOT EXISTS contractor_organization_id UUID "
        "REFERENCES contractor_organizations(id) ON DELETE SET NULL"
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_inspections_contractor_organization_id "
        "ON inspections (contractor_organization_id)"
    )


def downgrade() -> None:
    op.execute(
        "DROP INDEX IF EXISTS ix_inspections_contractor_organization_id"
    )
    op.execute(
        "ALTER TABLE inspections DROP COLUMN IF EXISTS contractor_organization_id"
    )
    op.execute("DROP INDEX IF EXISTS ix_contractor_organizations_name")
    op.execute("DROP TABLE IF EXISTS contractor_organizations")
