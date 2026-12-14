"""Add global_safety_rules table and update checklist_item_flags

Revision ID: 003_safety_rules_flags
Revises: 002_add_registration_requests
Create Date: 2026-11-23

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '003_safety_rules_flags'
down_revision = '002_add_registration_requests'
branch_labels = None
depends_on = None


def upgrade() -> None:
    # 1. Создаём таблицу global_safety_rules
    op.create_table(
        'global_safety_rules',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.uuid_generate_v4()),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('code', sa.String(100), nullable=False, unique=True),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('order_index', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )

    # 2. Добавляем новые колонки в checklist_item_flags
    with op.batch_alter_table('checklist_item_flags') as batch:
        # Добавляем foreign key колонку
        batch.add_column(sa.Column('safety_rule_id', postgresql.UUID(as_uuid=True), nullable=True))
        batch.add_column(sa.Column('photo_required_yes', sa.Boolean(), nullable=False, server_default='false'))
        batch.add_column(sa.Column('photo_required_no', sa.Boolean(), nullable=False, server_default='false'))
        batch.add_column(sa.Column('allow_na', sa.Boolean(), nullable=False, server_default='false'))

        # Создаём FK
        batch.create_foreign_key(
            'fk_checklist_item_flags_safety_rule_id',
            'global_safety_rules',
            ['safety_rule_id'],
            ['id'],
        )

    # 3. Удаляем старую колонку safety_rule (string)
    with op.batch_alter_table('checklist_item_flags') as batch:
        batch.drop_column('safety_rule')

    # 4. Удаляем старую колонку photo_required
    with op.batch_alter_table('checklist_item_flags') as batch:
        batch.drop_column('photo_required')


def downgrade() -> None:
    # 1. Восстанавливаем старые колонки
    with op.batch_alter_table('checklist_item_flags') as batch:
        batch.add_column(sa.Column('photo_required', sa.Boolean(), nullable=False, server_default='false'))
        batch.add_column(sa.Column('safety_rule', sa.Text(), nullable=True))

        # Удаляем FK и новые колонки
        batch.drop_constraint('fk_checklist_item_flags_safety_rule_id', type_='foreignkey')
        batch.drop_column('safety_rule_id')
        batch.drop_column('photo_required_yes')
        batch.drop_column('photo_required_no')
        batch.drop_column('allow_na')

    # 2. Удаляем таблицу
    op.drop_table('global_safety_rules')
