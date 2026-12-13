"""Make inspection_checklists.checklist_id nullable

Some checklist types may not have an active template yet.
Allow creating inspection checklists without a template ID,
to be linked later when a template is available.

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '009_make_checklist_id_nullable'
down_revision = '008_add_inspection_number_location'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.alter_column(
        'inspection_checklists',
        'checklist_id',
        existing_type=sa.UUID(),
        nullable=True,
    )


def downgrade() -> None:
    # First set NULLs to a dummy value, then re-apply NOT NULL
    op.execute("UPDATE inspection_checklists SET checklist_id = gen_random_uuid() WHERE checklist_id IS NULL")
    op.alter_column(
        'inspection_checklists',
        'checklist_id',
        existing_type=sa.UUID(),
        nullable=False,
    )
