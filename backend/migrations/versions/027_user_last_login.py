"""Время последнего входа пользователя.

Revision: 027_user_last_login
Down revision: 026_inspection_work_permits
"""
from alembic import op

revision = '027_user_last_login'
down_revision = '026_inspection_work_permits'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TABLE users ADD COLUMN IF NOT EXISTS last_login TIMESTAMPTZ")


def downgrade() -> None:
    op.execute("ALTER TABLE users DROP COLUMN IF EXISTS last_login")
