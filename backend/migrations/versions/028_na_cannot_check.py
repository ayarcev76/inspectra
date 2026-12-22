"""Причина Н/П «Невозможно проверить».

Revision: 028_na_cannot_check
Down revision: 027_user_last_login
"""
from alembic import op

revision = '028_na_cannot_check'
down_revision = '027_user_last_login'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        "ALTER TYPE \"NAType\" ADD VALUE IF NOT EXISTS 'cannot_check'"
    )


def downgrade() -> None:
    # PostgreSQL не поддерживает удаление значений enum без пересоздания типа.
    pass
