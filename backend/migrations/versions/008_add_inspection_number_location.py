"""Add number and location fields to inspections

Revision ID: 008_add_inspection_number_location
Revises: 007_switch_scope_enum, 007_inspection_source
Create Date: 2026-12-07

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '008_add_inspection_number_location'
down_revision = ('007_switch_scope_enum', '007_inspection_source')
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Add number column (unique, indexed)
    op.add_column('inspections', sa.Column('number', sa.String(50), nullable=True))
    op.create_index('ix_inspections_number', 'inspections', ['number'], unique=False)
    
    # Add location column
    op.add_column('inspections', sa.Column('location', sa.Text(), nullable=True))


def downgrade() -> None:
    op.drop_column('inspections', 'location')
    op.drop_index('ix_inspections_number', table_name='inspections')
    op.drop_column('inspections', 'number')
