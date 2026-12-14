"""Reconcile database schema with SQLAlchemy models.

Добавляет недостающие внешние ключи и уникальные ограничения, выравнивает
NOT NULL и убирает устаревшие объекты ручных SQL-миграций.

Revision: 014_schema_reconciliation
Down revision: 013_department_scope_enum
"""
from alembic import op

revision = '014_schema_reconciliation'
down_revision = '013_department_scope_enum'
branch_labels = None
depends_on = None


def _add_fk_if_missing(name: str, table: str, column: str, ref_table: str, ref_column: str) -> None:
    op.execute(
        f"""
        DO $$
        BEGIN
            IF NOT EXISTS (
                SELECT 1 FROM pg_constraint
                WHERE conname = '{name}'
                  AND conrelid = '{table}'::regclass
            ) THEN
                ALTER TABLE {table}
                    ADD CONSTRAINT {name}
                    FOREIGN KEY ({column})
                    REFERENCES {ref_table}({ref_column})
                    ON UPDATE CASCADE
                    ON DELETE RESTRICT;
            END IF;
        END $$;
        """
    )


def upgrade() -> None:
    # 1. Внешние ключи, объявленные в моделях, но отсутствующие в БД
    _add_fk_if_missing('checklists_type_code_fkey', 'checklists', 'type_code', 'checklist_types', 'code')
    _add_fk_if_missing(
        'checklists_organization_id_fkey', 'checklists', 'organization_id', 'organizations', 'id'
    )
    _add_fk_if_missing(
        'inspection_checklists_checklist_type_code_fkey',
        'inspection_checklists',
        'checklist_type_code',
        'checklist_types',
        'code',
    )

    # 2. Уникальность ролей пользователя (NULL enterprise_id считаем равным)
    op.execute(
        """
        DO $$
        BEGIN
            IF NOT EXISTS (
                SELECT 1 FROM pg_constraint WHERE conname = 'uq_user_role_enterprise'
            ) THEN
                ALTER TABLE user_roles
                    ADD CONSTRAINT uq_user_role_enterprise
                    UNIQUE NULLS NOT DISTINCT (user_id, role, enterprise_id);
            END IF;
        END $$;
        """
    )

    # 3. NOT NULL + default для created_at/updated_at
    for table in (
        'checklist_types',
        'global_safety_rules',
        'registration_requests',
        'system_settings',
    ):
        op.execute(
            f"UPDATE {table} SET created_at = now() WHERE created_at IS NULL"
        )
        op.execute(
            f"UPDATE {table} SET updated_at = now() WHERE updated_at IS NULL"
        )
        op.execute(f"ALTER TABLE {table} ALTER COLUMN created_at SET DEFAULT now()")
        op.execute(f"ALTER TABLE {table} ALTER COLUMN updated_at SET DEFAULT now()")
        op.execute(f"ALTER TABLE {table} ALTER COLUMN created_at SET NOT NULL")
        op.execute(f"ALTER TABLE {table} ALTER COLUMN updated_at SET NOT NULL")

    # 4. Устаревшие колонки, оставшиеся от ручных SQL (нигде не используются)
    op.execute("ALTER TABLE inspections DROP COLUMN IF EXISTS number")
    op.execute("ALTER TABLE inspections DROP COLUMN IF EXISTS location")

    # 5. Легаси-тип enum, заменённый в 007_switch_scope_enum
    op.execute("DROP TYPE IF EXISTS user_scope_level")


def downgrade() -> None:
    # 5. Восстанавливаем легаси-тип (пустой, без данных)
    op.execute(
        """
        DO $$
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'user_scope_level') THEN
                CREATE TYPE user_scope_level AS ENUM ('admin', 'organization', 'enterprise', 'department');
            END IF;
        END $$;
        """
    )

    # 4. Возвращаем устаревшие колонки
    op.execute("ALTER TABLE inspections ADD COLUMN IF NOT EXISTS number VARCHAR")
    op.execute("ALTER TABLE inspections ADD COLUMN IF NOT EXISTS location TEXT")

    # 3. Возвращаем nullable для timestamp-колонок
    for table in (
        'checklist_types',
        'global_safety_rules',
        'registration_requests',
        'system_settings',
    ):
        op.execute(f"ALTER TABLE {table} ALTER COLUMN created_at DROP NOT NULL")
        op.execute(f"ALTER TABLE {table} ALTER COLUMN updated_at DROP NOT NULL")

    # 2. Уникальность ролей
    op.execute("ALTER TABLE user_roles DROP CONSTRAINT IF EXISTS uq_user_role_enterprise")

    # 1. Внешние ключи
    op.execute("ALTER TABLE inspection_checklists DROP CONSTRAINT IF EXISTS inspection_checklists_checklist_type_code_fkey")
    op.execute("ALTER TABLE checklists DROP CONSTRAINT IF EXISTS checklists_organization_id_fkey")
    op.execute("ALTER TABLE checklists DROP CONSTRAINT IF EXISTS checklists_type_code_fkey")
