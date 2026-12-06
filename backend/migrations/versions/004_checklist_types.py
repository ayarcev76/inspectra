"""Add checklist_types table and migrate existing data

Revision ID: 004_checklist_types
Revises: 003_safety_rules_flags
Create Date: 2026-12-06

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision = '005_checklist_types'
down_revision = '003_safety_rules_flags'
branch_labels = None
depends_on = None

# Существующие типы из хардкода для миграции
EXISTING_TYPES = [
    ('repair', 'Ремонтные работы', 'Чек-лист для ремонтных работ'),
    ('hot_work', 'Огневые работы', 'Чек-лист для огневых работ'),
    ('work_at_height', 'Работы на высоте', 'Чек-лист для работ на высоте'),
    ('gas_dangerous', 'Газоопасные работы', 'Чек-лист для газоопасных работ'),
    ('earth_work', 'Земляные работы', 'Чек-лист для земляных работ'),
    ('lifting', 'Грузоподъёмные работы', 'Чек-лист для грузоподъёмных работ'),
    ('electrical', 'Электроустановки', 'Чек-лист для электробезопасности'),
    ('workspace', 'Рабочее место', 'Чек-лист для рабочего места'),
]


def upgrade() -> None:
    # 1. Включаем extension для UUID
    op.execute('CREATE EXTENSION IF NOT EXISTS pgcrypto')

    # 2. Создаём таблицу checklist_types
    op.create_table(
        'checklist_types',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True, server_default=sa.func.gen_random_uuid()),
        sa.Column('code', sa.String(50), nullable=False, unique=True),
        sa.Column('name', sa.String(100), nullable=False),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('order_index', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('created_at', sa.DateTime(), server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(), server_default=sa.func.now()),
    )
    op.create_index('ix_checklist_types_code', 'checklist_types', ['code'])

    # 2. Seed data — 8 типов
    op.bulk_insert(
        sa.table('checklist_types',
            sa.column('code', sa.String),
            sa.column('name', sa.String),
            sa.column('description', sa.Text),
            sa.column('is_active', sa.Boolean),
            sa.column('order_index', sa.Integer),
        ),
        [
            {
                'code': code,
                'name': name,
                'description': desc,
                'is_active': True,
                'order_index': i,
            }
            for i, (code, name, desc) in enumerate(EXISTING_TYPES)
        ],
    )

    # 3. Обновляем checklists: rename type -> type_code
    op.alter_column('checklists', 'type', new_column_name='type_code')

    # 4. Обновляем inspection_checklists: rename checklist_type -> checklist_type_code
    op.alter_column('inspection_checklists', 'checklist_type', new_column_name='checklist_type_code')

    # 5. Обновляем inspection_assignments: rename checklist_type -> checklist_type_code
    op.alter_column('inspection_assignments', 'checklist_type', new_column_name='checklist_type_code')

    # 6. Обновляем monthly_plan_items: rename checklist_type -> checklist_type_code
    op.alter_column('monthly_plan_items', 'checklist_type', new_column_name='checklist_type_code')


def downgrade() -> None:
    # 1. Переименовываем колонки обратно
    op.alter_column('monthly_plan_items', 'checklist_type_code', new_column_name='checklist_type')
    op.alter_column('inspection_assignments', 'checklist_type_code', new_column_name='checklist_type')
    op.alter_column('inspection_checklists', 'checklist_type_code', new_column_name='checklist_type')
    op.alter_column('checklists', 'type_code', new_column_name='type')

    # 2. Удаляем таблицу
    op.drop_table('checklist_types')
