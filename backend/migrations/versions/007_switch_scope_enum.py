"""Switch user_roles.scope_level from user_scope_level to UserScopeLevel enum

Revision ID: 007_switch_scope_enum
Revises: 006_missing_enums
Create Date: 2026-12-07

"""
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision = '007_switch_scope_enum'
down_revision = '006_missing_enums'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Drop default first
    op.execute("ALTER TABLE user_roles ALTER COLUMN scope_level DROP DEFAULT")
    # Alter column to use new type
    op.execute("ALTER TABLE user_roles ALTER COLUMN scope_level TYPE \"UserScopeLevel\" USING scope_level::text::\"UserScopeLevel\"")
    # Set new default
    op.execute("ALTER TABLE user_roles ALTER COLUMN scope_level SET DEFAULT 'admin'::\"UserScopeLevel\"")


def downgrade() -> None:
    op.execute("ALTER TABLE user_roles ALTER COLUMN scope_level DROP DEFAULT")
    op.execute("ALTER TABLE user_roles ALTER COLUMN scope_level TYPE user_scope_level USING scope_level::text::\"user_scope_level\"")
    op.execute("ALTER TABLE user_roles ALTER COLUMN scope_level SET DEFAULT 'admin'::user_scope_level")
