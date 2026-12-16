"""Реквизиты подрядной организации: ИНН, руководитель, телефон, email.

Revision: 025_contractor_details
Down revision: 024_contractor_organizations
"""
from alembic import op

revision = '025_contractor_details'
down_revision = '024_contractor_organizations'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        "ALTER TABLE contractor_organizations "
        "ADD COLUMN IF NOT EXISTS inn VARCHAR(20)"
    )
    op.execute(
        "ALTER TABLE contractor_organizations "
        "ADD COLUMN IF NOT EXISTS responsible_person VARCHAR(255)"
    )
    op.execute(
        "ALTER TABLE contractor_organizations "
        "ADD COLUMN IF NOT EXISTS phone VARCHAR(50)"
    )
    op.execute(
        "ALTER TABLE contractor_organizations "
        "ADD COLUMN IF NOT EXISTS email VARCHAR(255)"
    )


def downgrade() -> None:
    op.execute(
        "ALTER TABLE contractor_organizations DROP COLUMN IF EXISTS email"
    )
    op.execute(
        "ALTER TABLE contractor_organizations DROP COLUMN IF EXISTS phone"
    )
    op.execute(
        "ALTER TABLE contractor_organizations DROP COLUMN IF EXISTS responsible_person"
    )
    op.execute(
        "ALTER TABLE contractor_organizations DROP COLUMN IF EXISTS inn"
    )
