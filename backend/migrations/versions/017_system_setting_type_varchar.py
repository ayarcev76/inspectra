"""Align system_settings.setting_type with the model (VARCHAR, not enum).

В старых БД колонка была ENUM setting_type_enum, а модель объявляет String(32).
Из-за расхождения INSERT/UPDATE из приложения падал с DatatypeMismatchError.

Revision: 017_system_setting_type_varchar
Down revision: 016_media_checksum
"""
from alembic import op

revision = '017_system_setting_type_varchar'
down_revision = '016_media_checksum'
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute(
        """
        DO $$
        BEGIN
            IF EXISTS (
                SELECT 1
                FROM information_schema.columns
                WHERE table_name = 'system_settings'
                  AND column_name = 'setting_type'
                  AND udt_name = 'setting_type_enum'
            ) THEN
                ALTER TABLE system_settings
                    ALTER COLUMN setting_type DROP DEFAULT;
                ALTER TABLE system_settings
                    ALTER COLUMN setting_type TYPE VARCHAR(32)
                    USING setting_type::text;
                ALTER TABLE system_settings
                    ALTER COLUMN setting_type SET DEFAULT 'boolean';
            END IF;
        END $$;
        """
    )
    op.execute("DROP TYPE IF EXISTS setting_type_enum")


def downgrade() -> None:
    op.execute(
        """
        DO $$
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'setting_type_enum') THEN
                CREATE TYPE setting_type_enum AS ENUM ('boolean', 'integer', 'string', 'json');
            END IF;
            IF EXISTS (
                SELECT 1
                FROM information_schema.columns
                WHERE table_name = 'system_settings'
                  AND column_name = 'setting_type'
                  AND udt_name = 'varchar'
            ) THEN
                ALTER TABLE system_settings
                    ALTER COLUMN setting_type DROP DEFAULT;
                ALTER TABLE system_settings
                    ALTER COLUMN setting_type TYPE setting_type_enum
                    USING setting_type::setting_type_enum;
                ALTER TABLE system_settings
                    ALTER COLUMN setting_type SET DEFAULT 'boolean'::setting_type_enum;
            END IF;
        END $$;
        """
    )
