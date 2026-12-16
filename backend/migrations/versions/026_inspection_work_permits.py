"""Наряды-допуски по видам работ повышенной опасности в инспекциях.

Revision: 026_inspection_work_permits
Down revision: 025_contractor_details
"""
from alembic import op

revision = '026_inspection_work_permits'
down_revision = '025_contractor_details'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        CREATE TABLE IF NOT EXISTS inspection_work_permits (
            id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
            inspection_id UUID NOT NULL REFERENCES inspections(id) ON DELETE CASCADE,
            checklist_type_code VARCHAR(50) NOT NULL,
            permit_number VARCHAR(255),
            permit_issued_at DATE,
            is_absent BOOLEAN NOT NULL DEFAULT FALSE,
            created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
            updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
            CONSTRAINT uq_inspection_work_permits_inspection_type
                UNIQUE (inspection_id, checklist_type_code)
        )
        """
    )
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_inspection_work_permits_inspection_id "
        "ON inspection_work_permits (inspection_id)"
    )


def downgrade() -> None:
    op.execute("DROP INDEX IF EXISTS ix_inspection_work_permits_inspection_id")
    op.execute("DROP TABLE IF EXISTS inspection_work_permits")
