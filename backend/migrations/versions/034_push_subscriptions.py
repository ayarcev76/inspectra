"""Push-подписки браузеров и токены мобильных устройств.

Revision: 034_push_subscriptions
Down revision: 033_inspection_started_event
"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision = '034_push_subscriptions'
down_revision = '033_inspection_started_event'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        'web_push_subscriptions',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column(
            'user_id',
            UUID(as_uuid=True),
            sa.ForeignKey('users.id', ondelete='CASCADE'),
            nullable=False,
        ),
        sa.Column('endpoint', sa.Text(), nullable=False, unique=True),
        sa.Column('p256dh', sa.String(512), nullable=False),
        sa.Column('auth', sa.String(512), nullable=False),
        sa.Column('user_agent', sa.String(512), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index(
        'ix_web_push_subscriptions_user_id',
        'web_push_subscriptions',
        ['user_id'],
    )

    op.create_table(
        'mobile_push_tokens',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column(
            'user_id',
            UUID(as_uuid=True),
            sa.ForeignKey('users.id', ondelete='CASCADE'),
            nullable=False,
        ),
        sa.Column('token', sa.String(1024), nullable=False, unique=True),
        sa.Column('platform', sa.String(16), nullable=False, server_default='android'),
        sa.Column('device_id', sa.String(255), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index(
        'ix_mobile_push_tokens_user_id',
        'mobile_push_tokens',
        ['user_id'],
    )


def downgrade() -> None:
    op.drop_index('ix_mobile_push_tokens_user_id', table_name='mobile_push_tokens')
    op.drop_table('mobile_push_tokens')
    op.drop_index('ix_web_push_subscriptions_user_id', table_name='web_push_subscriptions')
    op.drop_table('web_push_subscriptions')
