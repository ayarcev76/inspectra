import os
import sys
from logging.config import fileConfig
from sqlalchemy import engine_from_config, pool

from alembic import context

# Добавляем /app в Python path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))

config = context.config
database_url = os.environ.get("DATABASE_URL") or config.get_main_option("sqlalchemy.url")
if database_url:
    config.set_main_option("sqlalchemy.url", database_url.replace("+asyncpg", ""))

if config.config_file_name is not None:
    fileConfig(config.config_file_name)

from src.models.base import Base
from src.models.user import User, UserRoleEntry
from src.models.organization import Organization, ContractorOrganization
from src.models.checklist_type import ChecklistType
from src.models.checklist import Checklist, ChecklistSection, ChecklistItem, ChecklistNormativeRef, ChecklistItemFlags, ChecklistItemTimeEstimate, GlobalSafetyRule
from src.models.inspection import Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto, InspectionWorkPermit, Enterprise, SubDepartment
from src.models.system_setting import SystemSetting
from src.models.biometric import BiometricDevice

target_metadata = Base.metadata

def run_migrations_offline() -> None:
    url = config.get_main_option("sqlalchemy.url")
    context.configure(url=url, target_metadata=target_metadata, literal_binds=True)
    with context.begin_transaction():
        context.run_migrations()

def run_migrations_online() -> None:
    connectable = engine_from_config(
        config.get_section(config.config_ini_section),
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )
    with connectable.connect() as connection:
        # 001_base использует uuid_generate_v4() — расширение должно существовать
        # до первой миграции (uuid-ossp является trusted extension в PG 13+).
        connection.exec_driver_sql('CREATE EXTENSION IF NOT EXISTS "uuid-ossp"')
        connection.commit()

        context.configure(connection=connection, target_metadata=target_metadata)
        with context.begin_transaction():
            context.run_migrations()

if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
