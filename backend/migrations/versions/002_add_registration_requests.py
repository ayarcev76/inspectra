"""Add registration_requests table

Revision ID: 002_add_registration_requests
Revises: 001_base
Create Date: 2026-11-20

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '002_add_registration_requests'
down_revision = '001_base'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        'registration_requests',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, default=sa.func.uuid_generate_v4()),
        sa.Column('full_name', sa.String(255), nullable=False),
        sa.Column('email', sa.String(255), nullable=False, unique=True, index=True),
        sa.Column('manager_email', sa.String(255), nullable=True),
        sa.Column('password_hash', sa.String(255), nullable=False),
        sa.Column('password_salt', sa.String(255), nullable=False, server_default=''),
        sa.Column('status', sa.String(20), nullable=False, server_default='pending', index=True),
        sa.Column('rejected_reason', sa.Text(), nullable=True),
        sa.Column('approved_by_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('approved_at', sa.String(255), nullable=True),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
        sa.ForeignKeyConstraint(['approved_by_id'], ['users.id'],),
    )


def downgrade() -> None:
    op.drop_table('registration_requests')
