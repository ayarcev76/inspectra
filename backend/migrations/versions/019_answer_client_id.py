"""Add client_answer_id for idempotent offline answer sync.

Повторная отправка ответа с тем же client_answer_id не создаёт дубликат
и не считается конфликтом; уникальность — в пределах чек-листа инспекции.

Revision: 019_answer_client_id
Down revision: 018_drop_registration_password_salt
"""
from alembic import op

revision = '019_answer_client_id'
down_revision = '018_drop_registration_password_salt'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        "ALTER TABLE inspection_item_answers "
        "ADD COLUMN IF NOT EXISTS client_answer_id VARCHAR(64)"
    )
    op.execute(
        "CREATE UNIQUE INDEX IF NOT EXISTS "
        "uq_inspection_item_answers_ic_client_answer "
        "ON inspection_item_answers (inspection_checklist_id, client_answer_id) "
        "WHERE client_answer_id IS NOT NULL"
    )


def downgrade() -> None:
    op.execute(
        "DROP INDEX IF EXISTS uq_inspection_item_answers_ic_client_answer"
    )
    op.execute(
        "ALTER TABLE inspection_item_answers "
        "DROP COLUMN IF EXISTS client_answer_id"
    )
