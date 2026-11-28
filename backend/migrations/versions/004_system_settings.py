"""Add system_settings table

Revision ID: 004_system_settings
Revises: 003_safety_rules_flags
Create Date: 2026-11-28

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '004_system_settings'
down_revision = '003_safety_rules_flags'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        'system_settings',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('key', sa.String(128), nullable=False, unique=True),
        sa.Column('value', postgresql.JSONB(), nullable=False, server_default='{}'),
        sa.Column('setting_type', sa.String(32), nullable=False, server_default='boolean'),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )
    op.create_index('ix_system_settings_key', 'system_settings', ['key'])


def downgrade() -> None:
    op.drop_index('ix_system_settings_key', table_name='system_settings')
    op.drop_table('system_settings')
