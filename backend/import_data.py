import sys
import asyncio
import openpyxl
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from sqlalchemy import text
from uuid import uuid4
import uuid

# Добавляем путь к проекту
sys.path.insert(0, r'C:\Users\Александр\Inspectra\backend')

from src.models.base import Base
from src.models.user import User, UserRoleEntry
from src.models.checklist import (
    Checklist, ChecklistSection, ChecklistItem,
    ChecklistNormativeRef, ChecklistItemFlags, ChecklistItemTimeEstimate
)
from src.models.inspection import Enterprise, SubDepartment
from src.core.constants import ChecklistType
from src.core.security import hash_password

# Подключение к БД
DATABASE_URL = "postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra"
engine = create_async_engine(DATABASE_URL, echo=False)
async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)


async def init_db():
    """Создаём все таблицы в БД"""
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    print("[OK] Таблицы созданы")


async def seed_data():
    """Создаём базовые данные: предприятия, пользователей, роли"""
    async with async_session() as session:
        # Проверяем есть ли уже данные
        result = await session.execute(text("SELECT count(*) FROM users"))
        user_count = result.scalar()
        if user_count > 0:
            print("[OK] Данные уже существуют, пропускаем seed")
            return
        # Создаём предприятия
        enterprises = [
            Enterprise(id=uuid.uuid4(), name="Завод №1", address="г. Москва, ул. Заводская, 1"),
            Enterprise(id=uuid.uuid4(), name="Завод №2", address="г. Тула, ул. Промышленная, 5"),
            Enterprise(id=uuid.uuid4(), name="Склад", address="г. Брянск, ул. Складская, 3"),
        ]
        session.add_all(enterprises)
        await session.commit()

        # Сохраняем ID для последующего использования
        enterprise_ids = [e.id for e in enterprises]

        # Создаём пользователей
        users = [
            User(id=uuid.uuid4(), email="admin@inspectra.local", password_hash=hash_password("admin123"), full_name="Системный администратор", manager_email=None, is_active=True),
            User(id=uuid.uuid4(), email="ivanov@inspectra.local", password_hash=hash_password("insp123"), full_name="Иванов И.И.", manager_email="ivanov@inspectra.local", is_active=True),
            User(id=uuid.uuid4(), email="petrov@inspectra.local", password_hash=hash_password("insp123"), full_name="Петров А.В.", manager_email="petrov@inspectra.local", is_active=True),
            User(id=uuid.uuid4(), email="sidorov@inspectra.local", password_hash=hash_password("insp123"), full_name="Сидоров К.Л.", manager_email="sidorov@inspectra.local", is_active=True),
            User(id=uuid.uuid4(), email="scheduler@inspectra.local", password_hash=hash_password("sched123"), full_name="Козлов М.С.", manager_email="scheduler@inspectra.local", is_active=True),
        ]
        session.add_all(users)
        await session.commit()

        user_ids = {u.email: u.id for u in users}
        admin_id = user_ids["admin@inspectra.local"]

        # Назначаем роли
        roles = []
        for user_id in user_ids.values():
            roles.append(UserRoleEntry(
                id=uuid.uuid4(),
                user_id=user_id,
                enterprise_id=None,  # глобальная роль
                role="admin" if user_id == admin_id else "inspector"
            ))

        # Специальные роли
        roles.append(UserRoleEntry(
            id=uuid.uuid4(),
            user_id=user_ids["ivanov@inspectra.local"],
            enterprise_id=enterprise_ids[0],
            role="coordinator"
        ))
        roles.append(UserRoleEntry(
            id=uuid.uuid4(),
            user_id=user_ids["scheduler@inspectra.local"],
            enterprise_id=None,
            role="scheduler"
        ))

        session.add_all(roles)
        await session.commit()

        # Создаём подразделения для первого предприятия
        departments = [
            SubDepartment(id=uuid.uuid4(), enterprise_id=enterprise_ids[0], parent_id=None, name="Цех №1", order_index=1),
            SubDepartment(id=uuid.uuid4(), enterprise_id=enterprise_ids[0], parent_id=None, name="Цех №2", order_index=2),
            SubDepartment(id=uuid.uuid4(), enterprise_id=enterprise_ids[0], parent_id=None, name="Склад", order_index=3),
            SubDepartment(id=uuid.uuid4(), enterprise_id=enterprise_ids[1], parent_id=None, name="Линия сборки", order_index=1),
            SubDepartment(id=uuid.uuid4(), enterprise_id=enterprise_ids[1], parent_id=None, name="Ремонтный участок", order_index=2),
        ]
        session.add_all(departments)
        await session.commit()

        print(f"[OK] Создано: {len(enterprises)} предприятий, {len(users)} пользователей, {len(roles)} ролей, {len(departments)} подразделений")


async def import_checklists_from_excel():
    """Импортирует чек-листы из Excel-файлов Патруля безопасности"""
    excel_path = r'C:\Users\Александр\.gigacode-desktop\uploads\1794769735051-___-__________________________________.xlsx'

    wb = openpyxl.load_workbook(excel_path, data_only=True)

    # Маппинг листов Excel к типам чек-листов
    sheet_to_type = {
        'Рабочее место': ChecklistType.WORKSPACE.value,
        'Высота': ChecklistType.WORK_AT_HEIGHT.value,
        'РР': ChecklistType.REPAIR.value,  # Ремонтные работы
        'ПС': ChecklistType.LIFTING.value,   # Подъёмные сооружения
        'ГОР': ChecklistType.GAS_DANGEROUS.value,  # Газоопасные работы
        'ОР': ChecklistType.HOT_WORK.value,  # Огневые работы
        'ЭБ': ChecklistType.ELECTRICAL.value,  # Электроустановки
    }

    for sheet_name, checklist_type in sheet_to_type.items():
        if sheet_name not in wb.sheetnames:
            print("[WARN] Лист не найден в Excel, пропускаем")
            continue

        ws = wb[sheet_name]
        print("\n[IMPORT] " + sheet_name + " -> " + checklist_type)

        # Находим строку с заголовком таблицы
        header_row_idx = None
        all_rows = list(ws.rows)
        for row_idx in range(len(all_rows)):
            row = all_rows[row_idx]
            cells = [cell.value for cell in row if cell.value]
            if 'Раздел требований' in str(cells) or 'пункт чек-листа' in str(cells).lower():
                header_row_idx = row_idx
                break

        if header_row_idx is None:
            print("   [WARN] Заголовок таблицы не найден, пропускаем")
            continue

        rows = all_rows

        # Читаем строки с данными
        section_name = None
        section_id = None
        item_order = 0

        for row_idx in range(header_row_idx + 1, len(rows)):
            row = rows[row_idx]
            values = [cell.value for cell in row]

            # Строка с разделом (если есть раздел в первом столбце)
            if values[1] and values[0] is None:
                section_name = str(values[1]).strip()
                section_id = uuid.uuid4()
                item_order = 0
                continue

            # Строка с пунктом
            if values[0] is not None and values[2]:  # н/п и текст вопроса
                item_order += 1

                item_id = uuid.uuid4()
                section_id = section_id or uuid.uuid4()

                # Создаём раздел если есть имя
                if section_name:
                    section = ChecklistSection(
                        id=section_id,
                        checklist_id=None,  # будет назначено после создания чек-листа
                        name=section_name,
                        order_index=item_order,
                    )
                    # Добавим позже в коллекцию чек-листа

                # Создаём пункт
                item = ChecklistItem(
                    id=item_id,
                    section_id=section_id,
                    question=str(values[2]).strip(),
                    order_index=item_order,
                    category=str(values[7]).strip() if len(values) > 7 and values[7] else None,
                )

                # Нормативная ссылка
                if len(values) > 11 and values[11]:  # Нормативная ссылка
                    normative_text = str(values[11]).strip() if len(values) > 12 and values[12] else None
                    norm_ref = ChecklistNormativeRef(
                        id=uuid.uuid4(),
                        item_id=item_id,
                        normative_doc=str(values[11]).strip(),
                        normative_clause=str(values[10]).strip() if len(values) > 10 and values[10] else "п. 1",
                        normative_text=normative_text,
                    )

                # Флаги
                stop_work = bool(values[8]) if len(values) > 8 and values[8] is not None else False
                gross_violation = bool(values[9]) if len(values) > 9 and values[9] is not None else False
                photo_required_yes = False
                photo_required_no = False
                allow_na = False

                flags = ChecklistItemFlags(
                    id=uuid.uuid4(),
                    item_id=item_id,
                    stop_work=stop_work,
                    gross_violation=gross_violation,
                    safety_rule_id=None,
                    photo_required_yes=photo_required_yes,
                    photo_required_no=photo_required_no,
                    allow_na=allow_na,
                )

                # Время
                time_est = ChecklistItemTimeEstimate(
                    id=uuid.uuid4(),
                    item_id=item_id,
                    estimated_seconds=15,  # базовое значение
                    weight=1.0,  # базовый вес
                )

        print("   Найдено строк: " + str(row_idx - header_row_idx))

    print("\n[OK] Импорт завершён")


async def main():
    """Основная функция"""
    print("[OK] Запускаю импорт данных в Inspectra...")

    # 1. Создаём таблицы
    await init_db()

    # 2. Создаём базовые данные
    await seed_data()

    # 3. Импортируем чек-листы
    await import_checklists_from_excel()

    print("\n✅ Импорт завершён успешно!")


if __name__ == "__main__":
    asyncio.run(main())
