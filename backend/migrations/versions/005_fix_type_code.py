"""Convert type_code from ENUM to VARCHAR

Revision ID: 005_fix_type_code
Revises: 005_checklist_types
Create Date: 2026-12-06

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '005_fix_type_code'
down_revision = '005_checklist_types'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Convert type_code from ENUM to VARCHAR
    op.execute('ALTER TABLE checklists ALTER COLUMN type_code TYPE VARCHAR(50)')
    op.execute('ALTER TABLE checklists ALTER COLUMN type_code DROP DEFAULT')
    
    # Same for inspection_checklists
    op.execute('ALTER TABLE inspection_checklists ALTER COLUMN checklist_type_code TYPE VARCHAR(50)')
    
    # Same for inspection_assignments
    op.execute('ALTER TABLE inspection_assignments ALTER COLUMN checklist_type_code TYPE VARCHAR(50)')
    
    # Same for monthly_plan_items
    op.execute('ALTER TABLE monthly_plan_items ALTER COLUMN checklist_type_code TYPE VARCHAR(50)')


def downgrade() -> None:
    # Re-create the ENUM type
    op.execute("CREATE TYPE checklisttype AS ENUM ('repair', 'hot_work', 'work_at_height', 'gas_dangerous', 'earth_work', 'lifting', 'electrical', 'workspace')")
    
    # Convert back to ENUM (best effort)
    op.execute("ALTER TABLE checklists ALTER COLUMN type_code TYPE checklisttype USING type_code::checklisttype")
    op.execute("ALTER TABLE inspection_checklists ALTER COLUMN checklist_type_code TYPE checklisttype USING checklist_type_code::checklisttype")
    op.execute("ALTER TABLE inspection_assignments ALTER COLUMN checklist_type_code TYPE checklisttype USING checklist_type_code::checklisttype")
    op.execute("ALTER TABLE monthly_plan_items ALTER COLUMN checklist_type_code TYPE checklisttype USING checklist_type_code::checklisttype")
