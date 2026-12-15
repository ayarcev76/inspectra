"""Widen client_answer_id for composite checklist:item local ids.

Мобильный клиент отправляет идемпотентный ключ вида
``<inspection_checklist_id>:<checklist_item_id>`` (73 символа), поэтому
VARCHAR(64) из миграции 019 недостаточно.

Revision: 021_widen_answer_client_id
Down revision: 020_biometric_devices
"""
from alembic import op

revision = '021_widen_answer_client_id'
down_revision = '020_biometric_devices'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        "ALTER TABLE inspection_item_answers "
        "ALTER COLUMN client_answer_id TYPE VARCHAR(255)"
    )


def downgrade() -> None:
    op.execute(
        "ALTER TABLE inspection_item_answers "
        "ALTER COLUMN client_answer_id TYPE VARCHAR(64)"
    )
