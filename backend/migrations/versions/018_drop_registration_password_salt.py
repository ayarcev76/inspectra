"""Drop unused registration_requests.password_salt column.

Пароли хранятся только как bcrypt-хеш; отдельная соль не используется.

Revision: 018_drop_registration_password_salt
Down revision: 017_system_setting_type_varchar
"""
from alembic import op

revision = '018_drop_registration_password_salt'
down_revision = '017_system_setting_type_varchar'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TABLE registration_requests DROP COLUMN IF EXISTS password_salt")


def downgrade() -> None:
    op.execute(
        "ALTER TABLE registration_requests "
        "ADD COLUMN IF NOT EXISTS password_salt VARCHAR(255) NOT NULL DEFAULT ''"
    )
