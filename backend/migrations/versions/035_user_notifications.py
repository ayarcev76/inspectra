"""Входящие уведомления пользователей (inbox).

Revision: 035_user_notifications
Down revision: 034_push_subscriptions
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import JSONB, UUID

revision = '035_user_notifications'
down_revision = '034_push_subscriptions'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        'user_notifications',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column(
            'user_id',
            UUID(as_uuid=True),
            sa.ForeignKey('users.id', ondelete='CASCADE'),
            nullable=False,
        ),
        sa.Column('event_key', sa.String(128), nullable=False),
        sa.Column('title', sa.String(255), nullable=False),
        sa.Column('body', sa.Text(), nullable=False, server_default=''),
        sa.Column('data', JSONB(), nullable=False, server_default=sa.text("'{}'::jsonb")),
        sa.Column('is_read', sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column('read_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_user_notifications_user_id', 'user_notifications', ['user_id'])
    op.create_index('ix_user_notifications_event_key', 'user_notifications', ['event_key'])
    op.create_index('ix_user_notifications_is_read', 'user_notifications', ['is_read'])
    op.create_index(
        'ix_user_notifications_user_read',
        'user_notifications',
        ['user_id', 'is_read'],
    )


def downgrade() -> None:
    op.drop_index('ix_user_notifications_user_read', table_name='user_notifications')
    op.drop_index('ix_user_notifications_is_read', table_name='user_notifications')
    op.drop_index('ix_user_notifications_event_key', table_name='user_notifications')
    op.drop_index('ix_user_notifications_user_id', table_name='user_notifications')
    op.drop_table('user_notifications')
