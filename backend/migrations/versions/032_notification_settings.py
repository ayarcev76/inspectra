"""Настройки уведомлений: события и получатели.

Revision: 032_notification_settings
Down revision: 031_role_model_manager_contractor
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision = '032_notification_settings'
down_revision = '031_role_model_manager_contractor'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        'notification_settings',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('event_key', sa.String(128), nullable=False),
        sa.Column('is_enabled', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('email_enabled', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('push_enabled', sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index(
        'ix_notification_settings_event_key',
        'notification_settings',
        ['event_key'],
        unique=True,
    )

    op.create_table(
        'notification_recipients',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column(
            'setting_id',
            UUID(as_uuid=True),
            sa.ForeignKey('notification_settings.id', ondelete='CASCADE'),
            nullable=False,
        ),
        sa.Column('recipient_type', sa.String(16), nullable=False),
        sa.Column('role', sa.String(32), nullable=True),
        sa.Column(
            'user_id',
            UUID(as_uuid=True),
            sa.ForeignKey('users.id', ondelete='SET NULL'),
            nullable=True,
        ),
        sa.Column('email', sa.String(255), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index(
        'ix_notification_recipients_setting_id',
        'notification_recipients',
        ['setting_id'],
    )


def downgrade() -> None:
    op.drop_index('ix_notification_recipients_setting_id', table_name='notification_recipients')
    op.drop_table('notification_recipients')
    op.drop_index('ix_notification_settings_event_key', table_name='notification_settings')
    op.drop_table('notification_settings')
