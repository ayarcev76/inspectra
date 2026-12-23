"""Событие «Начало инспекции» вместо «Назначена инспекция».

Существующая настройка inspection_assigned переименовывается в
inspection_started; получатели по умолчанию — руководитель подразделения
и подрядчик (если подрядная организация выбрана в инспекции).

Revision: 033_inspection_started_event
Down revision: 032_notification_settings
"""
from alembic import op

revision = '033_inspection_started_event'
down_revision = '032_notification_settings'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        UPDATE notification_settings
        SET event_key = 'inspection_started', updated_at = now()
        WHERE event_key = 'inspection_assigned'
        """
    )
    op.execute(
        """
        DELETE FROM notification_recipients
        WHERE setting_id IN (
            SELECT id FROM notification_settings WHERE event_key = 'inspection_started'
        )
        """
    )
    op.execute(
        """
        INSERT INTO notification_recipients
            (id, setting_id, recipient_type, role, created_at, updated_at)
        SELECT gen_random_uuid(), s.id, 'role', r.role, now(), now()
        FROM notification_settings s
        CROSS JOIN (VALUES ('department_manager'), ('contractor')) AS r(role)
        WHERE s.event_key = 'inspection_started'
        """
    )


def downgrade() -> None:
    op.execute(
        """
        UPDATE notification_settings
        SET event_key = 'inspection_assigned', updated_at = now()
        WHERE event_key = 'inspection_started'
        """
    )
    op.execute(
        """
        DELETE FROM notification_recipients
        WHERE setting_id IN (
            SELECT id FROM notification_settings WHERE event_key = 'inspection_assigned'
        )
        """
    )
    op.execute(
        """
        INSERT INTO notification_recipients
            (id, setting_id, recipient_type, role, created_at, updated_at)
        SELECT gen_random_uuid(), s.id, 'role', 'inspector', now(), now()
        FROM notification_settings s
        WHERE s.event_key = 'inspection_assigned'
        """
    )
