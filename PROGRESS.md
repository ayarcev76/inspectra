# Inspectra — Прогресс разработки

> Обновлено: 6 декабря 2026
> Версия: v1.9
> Статус: Фаза 1 завершена, критические баги исправлены, типы чек-листов редактируемые

---

## О продукте

**Inspectra** — система инспекций производственной безопасности для предприятий с несколькими локациями. Позволяет инспекторам заполнять чек-листы офлайн на производственных площадках, а координаторам и руководителям — планировать инспекции, смотреть результаты и генерировать автоматические отчёты.

### Целевые пользователи

| Роль | Scope | Что делает |
|------|-------|------------|
| **Admin** | Все предприятия | CRUD предприятий, пользователей, глобальные настройки |
| **Scheduler (Руководитель)** | Все предприятия | Годовой/месячный план, дашборды, отчёты |
| **Coordinator** | Одно предприятие | Распределение плана по подразделениям, назначение инспекторов |
| **Inspector** | Предприятие | Заполнение чек-листов на площадке (мобильное приложение) |

### Основной процесс

```
Scheduler: план на месяц → Coordinator: назначает инспекторов →
Inspector: заполняет чек-лист офлайн → Синхронизация →
Автоматические акты, докладные, еженедельная презентация (PPTX),
ежемесячный отчёт (PDF)
```

### Технологический стек

| Компонент | Технология |
|-----------|------------|
| **Бэкенд** | Python 3.11+, FastAPI, SQLAlchemy 2.0 (async), Alembic |
| **БД** | PostgreSQL 15 |
| **Очереди** | Celery + Redis |
| **Хранилище файлов** | MinIO (S3-compatible) |
| **Веб-интерфейс** | React 18 + TypeScript + Material-UI + React Query |
| **Мобильное приложение** | Flutter 3.16+ (проект создан, пустой) |
| **Контейнеры** | Docker + Docker Compose |

---

## Что сделано

### ✅ Фаза 0: Инициализация и разблокировка

#### 1. Git-репозиторий
- ✅ Инициализирован и версионирован
- ✅ `.gitignore` обновлён (`__pycache__`, `.env`, логи, временные файлы)
- ✅ 10 коммитов, чистая история

#### 2. Миграции базы данных
- ✅ **Миграция `001_base`** — полная миграция со всеми 17 таблицами и ENUM типами:
  - `users`, `user_roles`
  - `checklists`, `checklist_sections`, `checklist_items`
  - `checklist_normative_refs`, `checklist_item_flags`, `checklist_item_time_estimates`
  - `enterprises`, `sub_departments`
  - `inspections`, `inspection_checklists`, `inspection_item_answers`, `inspection_photos`
  - `inspection_assignments`, `monthly_plans`, `monthly_plan_items`
- ✅ **Миграция `002_add_registration_requests`** — система регистрации с одобрением
- ✅ Цепочка: `001_base → 002_add_registration_requests` подтверждена через `alembic history`
- ✅ PostgreSQL инициализирован и работает в Docker

#### 3. Исправления при запуске
- ✅ `run.py` исправлен: корректно добавляет `backend/src` в `sys.path`
- ✅ `debug=True` убран из FastAPI
- ✅ CORS настроен через переменные окружения (`CORS_ORIGINS`)
- ✅ `SAWarning` в `UserRoleEntry` исправлен (правильный `UniqueConstraint`)

#### 4. Docker-инфраструктура
- ✅ 7 сервисов в Docker Compose:
  - `postgres:15-alpine` (порт 5432)
  - `redis:7-alpine` (порт 6379)
  - `alpine/minio` (порты 9000/9001)
  - `backend` (FastAPI, порт 8000)
  - `celery-worker` (воркер задач)
  - `celery-beat` (планировщик)
  - `frontend` (Nginx, порт 80)
- ✅ Healthchecks для postgres, redis, minio, backend
- ✅ Network `inspectra-network`

---

### ✅ Фаза 1.1: Безопасность

#### Бэкенд
- ✅ **Заменён SHA-256 на bcrypt** в `src/core/security.py`:
  - Используется `bcrypt` 5.0.0 напрямую (passlib удалён)
  - 12 rounds для генерации уникальной соли
  - Хеши уникальны для каждого вызова (недетерминировано)
- ✅ `requirements.txt` обновлён: `passlib[bcrypt]==1.7.4` → `bcrypt==5.0.0`
- ✅ **Тесты обновлены**: `tests/test_core/test_security.py` — **10 тестов прошли**:
  - `test_hash_password_returns_string` — возвращает строку
  - `test_hashes_are_unique` — каждый вызов даёт уникальный хеш
  - `test_hash_verifies_correctly` — оба хеша проверяются одним паролем
  - `test_verify_password_correct` — верный пароль → True
  - `test_verify_password_incorrect` — неверный пароль → False
  - `test_password_empty` — обработка пустого пароля

#### Docker
- ✅ Образ `inspectra-backend` пересобран с `bcrypt==5.0.0`
- ✅ Все Docker-образы пересобраны и проверены

---

### ✅ Фаза 1.2: Фронтенд подключён к реальному API

#### Бэкенд API
- ✅ Созданы API-модули для фронтенда:
  - `frontend-web/src/api/checklists.ts` — GET/POST/PUT/DELETE
  - `frontend-web/src/api/platforms.ts` — предприятия и подразделения (дерево)
- ✅ API endpoints документированы:
  - `/checklists` — CRUD
  - `/platforms/enterprises` — CRUD предприятий
  - `/platforms/departments` — CRUD подразделений + дерево

#### Фронтенд — 5 страниц с real API (mock удалены):
1. ✅ **DashboardPage** — статистика из API (inspections count, compliance score)
2. ✅ **InspectionsPage** — таблица инспекций через API с фильтрами
3. ✅ **ChecklistsPage** — CRUD чек-листов через API
4. ✅ **PlatformsPage** — предприятия + подразделения (дерево)
5. ✅ **InspectionDetailPage** — детали инспекции через API

#### Типы обновлены:
- ✅ `frontend-web/src/types/inspection.ts` — `Inspection`, `InspectionChecklist`, `InspectionItemAnswer`, `InspectionPhoto`
- ✅ `frontend-web/src/types/checklist.ts` — `Checklist`, `ChecklistSection`, `ChecklistItem`, `NormativeRef`
- ✅ `frontend-web/src/types/platform.ts` — `Enterprise`, `SubDepartment`

#### Страницы с реальным API (ранее):
6. ✅ **LoginPage** — авторизация через API, JWT
7. ✅ **RegisterPage** — создание заявки на регистрацию
8. ✅ **RequestsPage** — управление заявками (approve/reject)
9. ✅ **UsersPage** — CRUD пользователей

#### Docker-фронтенд:
- ✅ Nginx раздает SPA корректно
- ✅ API proxy настроен на `backend:8000`
- ✅ Виртуальный хост `inspectra.example.com` настроен в `nginx.conf`

---

### ✅ Фаза 1.3: React Query — кэширование и инвалидация

#### Frontend
- ✅ Установлены: `@tanstack/react-query` + `@tanstack/react-query-devtools`
- ✅ **Создан queryClient** (`frontend-web/src/lib/queryClient.ts`):
  - `staleTime: 5 минут` — данные актуальны 5 мин
  - `retry: 2` — автоматический retry при ошибках
  - `refetchOnWindowFocus: false` — не спамить API
- ✅ **ReactQueryProvider** обернул `App` в `main.tsx`
- ✅ **Hooks созданы**:
  - `useInspections(filters?)` — список инспекций + фильтры
  - `useInspection(id?)` — одна инспекция
  - `useUsers(filters?)` — список пользователей
  - `useUser(id?)` — один пользователь
  - `useChecklists(is_active?)` — список чек-листов
  - `useDashboard()` → агрегация статистики
  - Мутации: `useDeleteInspection`, `useCreateInspection`, `useUpdateInspection`
  - Мутации: `useDeleteUser`, `useCreateUser`, `useUpdateUser`
- ✅ **Страницы обновлены на React Query**:
  - ✅ `DashboardPage` — использует `useDashboard()`
  - ✅ `InspectionsPage` — использует `useInspections()`

#### vite build:
- ✅ **663 КБ** (с React Query)
- ✅ **11.38 сек** на сборку

---

### ✅ Фаза 1.4: Smoke-тесты

- ✅ Создан `tests/test_smoke.py` — **13 тестов** для ключевых эндпоинтов:
  - `TestHealthEndpoint` — health check → 200
  - `TestAuthEndpoint` — login с правильным/неправильным паролем, JWT format
  - `TestUsersEndpoint` — protected routes (401 без токена, 200 с токеном)
  - `TestInspectionsEndpoint` — protected routes (401 без токена, 200 с токеном)
  - `TestChecklistsEndpoint` — protected routes (200 без auth)
- ✅ Docker-интеграция проверена (curl тесты прошли)

---

### ✅ Фаза 1.5: Стабильность фронтенда и роутинг

#### Исправления роутинга
- ✅ **Заменён `React.lazy` на обычные импорты** — устранена проблема с пустыми страницами при переходах между маршрутами
- ✅ `routes.tsx` теперь использует синхронную загрузку всех страниц
- ✅ `App.tsx` использует `Routes` из `routes.tsx` с `RouteGuard`
- ✅ `RouteGuard` исправлен: корректно проверяет `user.role` через `(user as any)?.role`
- ✅ Перенаправление при отсутствии роли — на главную (не циклическое)

#### Исправления API-клиентов
- ✅ `useDashboard.ts` — извлекает массив из `{total, items}` ответа API
- ✅ `inspections.ts` — добавлена обработка null и извлечение `data.items`
- ✅ `checklists.ts` — аналогично: `data.items || []`
- ✅ `users.ts` — откат к оригинальному формату (raw fetch с Authorization header)
- ✅ `platforms.ts` — добавлен `?` на `/inspections/` endpoints

#### Исправления бэкенда
- ✅ Добавлены колонки `score` и `violations_count` в модель `Inspection`
- ✅ `InspectionOut` и `InspectionListResponse` обновлены в схемах Pydantic
- ✅ `checklists.ts` — добавлен `/` к endpoint для устранения 307 redirects
- ✅ `users.py` — `user_roles` включён в ответ (нужен для ролевой фильтрации)

#### База данных
- ✅ Созданы тестовые данные: 3 инспекции, 1 предприятие, 1 подразделение
- ✅ Админ-пользователь: `admin@inspectra.ru` / `admin123`

#### Docker
- ✅ Все образы пересобраны с `--no-cache`
- ✅ Контейнеры перезапущены и проверены
- ✅ Frontend: 680 КБ (без code splitting)

#### Результаты
- ✅ **Дашборд** — работает, показывает 3 инспекции
- ✅ **Инспекции** — таблица с фильтрами по статусу
- ✅ **Чек-листы** — таблица (пустая, данных пока нет)
- ✅ **Пользователи** — таблица с 1 админом
- ✅ **Заявки** — страница загружается стабильно
- ✅ **Платформы** — предприятия и подразделения отображаются
- ✅ **Переключение между страницами** — мгновенное, без перезагрузки

---

### ✅ Фаза 1.6: Критические исправления авторизации и редактирования пользователей

#### Авторизация и токены
- ✅ **Automatic refresh token retry** (`frontend-web/src/api/client.ts`): при 401 axios автоматически обновляет access-токен через `/api/v1/auth/refresh`, retry-очередь для concurrent-запросов
- ✅ **Logout endpoint** (`backend/src/api/v1/auth.py`): `POST /auth/logout` с инвалидацией refresh-токена
- ✅ **Token blacklist** (`backend/src/core/token_blacklist.py`): in-memory blacklist с периодической очисткой каждые 5 минут
- ✅ **Auth dependency check** (`backend/src/api/deps.py`): проверка токена в blacklist при каждом запросе
- ✅ **Refresh token rotation**: каждый рефреш блокирует старый токен в blacklist
- ✅ **authStore** (`frontend-web/src/stores/authStore.ts`): убран `persist` middleware (бесконечный лоадер), синхронное чтение localStorage при инициализации
- ✅ **Logout on backend**: `authStore.logout()` вызывает `/api/v1/auth/logout` перед очисткой state

#### Защита API
- ✅ **Все бизнес-эндпоинты защищены** `Depends(get_current_user)`:
  - `checklists.py` — 7 endpoints
  - `inspections.py` — 17 endpoints
  - `media.py` — 3 endpoints
  - `platforms.py` — 7 endpoints
  - `reports.py` — 3 endpoints
- ✅ Неавторизованные запросы получают 401/403

#### JWT конфигурация
- ✅ **JWT_SECRET** вынесен в `.env` (production key сгенерирован)
- ✅ **Настройки из окружения**: `JWT_ACCESS_TOKEN_MINUTES` (15), `JWT_REFRESH_TOKEN_DAYS` (7)
- ✅ **CORS_ORIGINS**: `field_validator` для обработки строки из `.env` и списка по умолчанию
- ✅ **Шаблон окружения**: `backend/.env.example` создан
- ✅ **Docker Compose**: JWT vars добавлены в `backend` и `celery-worker` сервисы

#### Редактирование пользователей
- ✅ **UsersPage.tsx** — полностью переписан:
  - `editingUserIdRef` (ref вместо state) — без лишних ре-рендеров
  - `Dialog key={openDialog}` — пересоздание диалога при каждом открытии
  - Явные `id` на `TextField` (`dialog-name`, `dialog-email`)
  - `setSearch('')` при **открытии** диалога, а не при закрытии
  - `openEditDialog` / `openAddDialog` / `closeDialog` вместо `handleOpenDialog` / `handleCloseDialog`
  - `alert()` с конкретным сообщением об ошибке API
- ✅ **UserUpdate schema** (`backend/src/schemas/user.py`): добавлено `role: Optional[str]`
- ✅ **update_user endpoint** (`backend/src/api/v1/users.py`):
  - Обновление роли отдельно от полей пользователя
  - Рефетч пользователя после `commit()` для корректной загрузки `user_roles`
  - Исправлен `MissingGreenlet` error (commit + refresh через отдельный DB call)

#### Исправления базы данных
- ✅ **Admin password**: обновлён bcrypt-хеш (значения — см. защищённый менеджер секретов)
- ✅ **Inspector password**: обновлён bcrypt-хеш (значения — см. защищённый менеджер секретов)

#### Результаты
- ✅ Авторизация работает стабильно, токены обновляются автоматически
- ✅ Редактирование пользователей сохраняет имя, email и роль
- ✅ Поиск не засоряется email при закрытии диалога
- ✅ Все API endpoints требуют авторизацию
- ✅ Логин/выход работает корректно

---

### ✅ Фаза 1.7: Множественные роли пользователей

Изначально архитектура предусматривала, что у пользователя может быть несколько ролей через таблицу `user_roles`. Реализация была заблокирована — API и фронтенд работали только с одной ролью. Исправлено.

#### Бэкенд — модели и схемы
- ✅ **UserCreate** (`backend/src/schemas/user.py`): добавлено `roles: Optional[List[str]]`
- ✅ **UserUpdate**: заменено `role: Optional[str]` → `roles: Optional[List[str]]`
- ✅ **UserOut**: `user_roles: List[UserRoleOut]` — типизированный массив (исправлен порядок определения схем)

#### Бэкенд — API endpoints
- ✅ **POST /users/**: создаёт `UserRoleEntry` для каждой роли из `body.roles`
- ✅ **PUT /users/{id}**: полностью заменяет список ролей — удаляет старые `UserRoleEntry`, создаёт новые
- ✅ **/auth/login**: возвращает `roles: [r.role for r in roles]` — массив всех ролей в JWT и user-объекте
- ✅ **/auth/refresh**: аналогично — обновляет roles из БД при каждом рефреше
- ✅ **deps.py**: добавлены `require_role(required_role)` и `require_any_role(required_roles)` для проверки ролей

#### Бэкенд — JWT токены
- ✅ Payload: `{"sub": user_id, "roles": ["admin", "scheduler"]}` — массив вместо строки
- ✅ Ролевая проверка: `roles` array in JWT, `requires_role` checks membership

#### Фронтенд — типы
- ✅ **User** (`frontend-web/src/types/user.ts`): `role: UserRole` → `roles: UserRole[]`
- ✅ **User**: добавлено `user_roles: UserRoleEntry[]` для полного ответа API
- ✅ **UserRole** (`frontend-web/src/types/common.ts`):
  - Убраны несуществующие `'manager'`, `'viewer'`
  - Актуальный ENUM: `'admin' | 'inspector' | 'coordinator' | 'scheduler'`
- ✅ **UserRoleEntry**: добавлен интерфейс для объектов ролей

#### Фронтенд — авторизация и навигация
- ✅ **RouteGuard.tsx**: `user?.roles?.includes(requiredRole)` — проверка по массиву
- ✅ **AppLayout.tsx**: `getVisibleNavItems(userRoles: string[])` — фильтрация меню по всем ролям
- ✅ **authStore.ts**: работает с `user.roles` без изменений (синхронизация через API)

#### Фронтенд — UsersPage
- ✅ **Multi-select**: `<Select multiple>` с чекбоксами для выбора нескольких ролей
- ✅ **Отображение**: Chip-теги для каждой роли в таблице (разные цвета для admin/coordinator/scheduler/inspector)
- ✅ **Фильтрация**: по любой роли пользователя
- ✅ **Отправка**: `POST/PUT` с `roles: UserRole[]` массивом

#### Тестирование
- ✅ `POST /auth/login` → `"roles": ["admin", "scheduler"]` в ответе
- ✅ `PUT /users/{id}` → `user_roles` содержит 2 записи (admin + scheduler)
- ✅ JWT токен декодируется с массивом `roles`
- ✅ Frontend build: **684 КБ**, 23.56 сек — без ошибок типов

#### Результаты
- ✅ Пользователь может иметь несколько ролей (admin + inspector + coordinator и т.д.)
- ✅ JWT токен содержит все роли, ролевые проверки работают корректно
- ✅ UsersPage: multi-select, отображение всех ролей через Chip-теги
- ✅ RouteGuard и AppLayout фильтруют доступ по массиву ролей
- ✅ Backward compatible: если ролей нет, используется `["inspector"]` по умолчанию

---

### ✅ Фаза 1.8: Критические исправления и улучшение UX (6 декабря 2026)

#### Backend — критические баги авторизации и безопасности
- ✅ **Blacklist не работал** — проверялся по JWT-токену, добавлялся по `refresh_id`. Исправлено: blacklist теперь работает по самому JWT-токену (`token_blacklist.py`, `deps.py`, `auth_service.py`)
- ✅ **Refresh rotation сломан** — `refresh_id` не сохранялся в токене. Убран `refresh_id` полностью, rotation работает по JWT-токену (`auth_service.py`, `auth.py`, `schemas/auth.py`)
- ✅ **ORM-объекты в response** — FastAPI не мог сериализовать UUID/datetime. Все list-запросы обернуты в `list()`, response_model уже был (`inspections.py`, `checklists.py`, `organizations.py`, `media.py`)
- ✅ **Авто-commit конфликт** — endpoint'ы делали commit явно, get_db тоже. Авто-commit обернут в try/except (`dependencies.py`)
- ✅ **run_in_executor конфликт** — конфликт с async event loop. Заменено на `asyncio.to_thread()` (`media.py`)
- ✅ **N+1 запросы** — `db.get(ChecklistItem)` в цикле. Batch-load через `id.in_(...)` (`reports.py`)
- ✅ **Дублирование scope logic** — 60 строк дубликата × 4 места. Вынесено в `_compute_scope()` static method (`auth_service.py`)
- ✅ **Антипаттерн `__import__('sqlalchemy')`** — заменён на proper imports (`inspection_service.py`)

#### Frontend — улучшения
- ✅ **authStore — нет проверки TTL** — токен загружался из localStorage без проверки. Добавлена `isJwtValid()` — парсит JWT exp claim, сбрасывает сессию если истёк (`authStore.ts`)
- ✅ **PlansPage — useState вместо useEffect** — loadData мог вызваться дважды. Заменено на `useEffect` (`PlansPage.tsx`)
- ✅ **Множественные flush в цикле** — 200 flush-ей для чек-листа. Один flush в конце (`checklists.py` — backend)

#### Frontend — UX
- ✅ **"Безопасность" переименована в "Ключевые правила"** — убран отдельный пункт меню, добавлена вкладка в `/checklists` (`routes.tsx`, `AppLayout.tsx`, `ChecklistsPage.tsx`)
- ✅ **Дерево организаций** — добавлены стрелки для сворачивания/разворачивания узлов (`OrganizationsPage.tsx`)
- ✅ **Логотип увеличен** — шрифт с `1.15rem` до `2.0rem`, щит с `40×40` до `56×56` (`AppLayout.tsx`)

#### Тесты
- ✅ `test_auth_service.py` — обновлены все тесты (убран `refresh_id`)
- ✅ `test_auth_integration.py` — обновлены refresh/logout тесты

---

### ✅ Фаза 1.9: Редактируемые типы чек-листов (6 декабря 2026)

#### Backend — новая сущность ChecklistType
- ✅ **Модель `ChecklistType`** — таблица `checklist_types` с полями: `id`, `code`, `name`, `description`, `is_active`, `order_index`, `created_at`, `updated_at` (`models/checklist_type.py`)
- ✅ **Pydantic схемы** — `ChecklistTypeBase`, `ChecklistTypeCreate`, `ChecklistTypeUpdate`, `ChecklistTypeOut`, `ChecklistTypeListResponse` (`schemas/checklist_type.py`)
- ✅ **API endpoints** — 5 CRUD endpoint'ов: `GET /`, `GET /{id}`, `POST /`, `PUT /{id}`, `DELETE /{id}` (`api/v1/checklist_types.py`)
- ✅ **Регистрация роута** — добавлен в `router.py` с тегом `checklist-types`
- ✅ **Экспорт моделей/схем** — `ChecklistType` добавлен в `models/__init__.py` и `schemas/__init__.py`
- ✅ **Миграция `006`** — SQL-миграция с созданием таблицы и seed-данными (`migrations/migration_006_checklist_types.sql`)
- ✅ **Seed данные** — 8 типов из старого хардкода: repair, hot_work, work_at_height, gas_dangerous, earth_work, lifting, electrical, workspace

#### Frontend — страница CRUD типов
- ✅ **ChecklistTypesPage** — новая страница с таблицей, пагинацией, диалогом создания/редактирования (`pages/ChecklistTypesPage.tsx`)
- ✅ **Вкладка "Типы"** — добавлена в `ChecklistsPage.tsx` рядом с "Чек-листы" и "Ключевые правила"
- ✅ **API client** — `checklistTypes.ts` с функциями: `getChecklistTypes`, `createChecklistType`, `updateChecklistType`, `deleteChecklistType`
- ✅ **Исправление типов** — API client импортирует `ChecklistTypeEntity` вместо строкового типа (`api/checklistTypes.ts`)

#### Frontend — интеграция в редактор чек-листов
- ✅ **CHECKLIST_TYPES удалён из хардкода** — `ChecklistEditorPage.tsx` теперь загружает типы из API при монтировании
- ✅ **Динамический dropdown** — тип чек-листа выбирается из списка, загруженного через `getChecklistTypes()`

---

## API Reference

### Аутентификация
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `POST` | `/api/v1/auth/login` | JWT login (email+password) | Все |
| `POST` | `/api/v1/auth/refresh` | Обновление токена (ротация) | Все |
| `POST` | `/api/v1/auth/logout` | Выход + инвалидация токена | Auth |

### Регистрация
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `POST` | `/api/v1/registration/request` | Создать заявку | Публично |
| `GET` | `/api/v1/registration/requests` | Список заявок | Admin |
| `GET` | `/api/v1/registration/requests/{id}` | Детали заявки | Admin |
| `PATCH` | `/api/v1/registration/requests/{id}/approve` | Одобрить заявку | Admin |
| `PATCH` | `/api/v1/registration/requests/{id}/reject` | Отклонить заявку | Admin |
| `DELETE` | `/api/v1/registration/requests/{id}` | Удалить заявку | Admin |

### Пользователи
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `GET` | `/api/v1/users/` | Список пользователей (admin, с user_roles) | Admin |
| `GET` | `/api/v1/users/{id}` | Детали пользователя | Admin |
| `POST` | `/api/v1/users/` | Создать пользователя | Admin |
| `PUT` | `/api/v1/users/{id}` | Обновить пользователя | Admin |
| `DELETE` | `/api/v1/users/{id}` | Удалить пользователя | Admin |

### Чек-листы
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `GET` | `/api/v1/checklists` | Список чек-листов | Все |
| `POST` | `/api/v1/checklists` | Создать чек-лист | Admin |
| `GET` | `/api/v1/checklists/{id}` | Детали чек-листа | Все |
| `PUT` | `/api/v1/checklists/{id}` | Обновить | Admin |
| `DELETE` | `/api/v1/checklists/{id}` | Архивировать | Admin |

### Инспекции
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `GET` | `/api/v1/inspections` | Список (filtered by role) | Все |
| `POST` | `/api/v1/inspections` | Создать инспекцию | Admin |
| `PATCH` | `/api/v1/inspections/{id}/status` | Изменить статус | Inspector, Admin |
| `GET` | `/api/v1/inspections/{id}` | Детали | Все |
| `POST` | `/api/v1/inspections/{id}/answers` | Пакетная отправка ответов | Inspector |

### Фото и медиа
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `POST` | `/api/v1/media/upload` | Загрузка фото | Inspector |
| `GET` | `/api/v1/media/{id}/presigned` | Presigned URL | Inspector |

### Отчёты
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `GET` | `/api/v1/reports/{id}/export` | Экспорт инспекции (PDF/Excel) | Admin |

### Площадки
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `GET` | `/api/v1/platforms/enterprises/` | Список предприятий | Все |
| `GET` | `/api/v1/platforms/departments/` | Подразделения | Все |
| `GET` | `/api/v1/platforms/departments/tree` | Дерево подразделений | Все |

### Организации (альтернативный API)
| Метод | Путь | Описание | Доступ |
|-------|------|----------|--------|
| `GET` | `/api/v1/inspections/enterprises/` | Список предприятий | Все |
| `GET` | `/api/v1/inspections/departments/` | Подразделения | Все |
| `POST` | `/api/v1/inspections/enterprises/` | Создать предприятие | Все |
| `POST` | `/api/v1/inspections/departments/` | Создать подразделение | Все |
| `GET` | `/api/v1/inspections/plans/` | Месячные планы | Все |
| `POST` | `/api/v1/inspections/plans/` | Создать план | Все |
| `GET` | `/api/v1/inspections/assignments/` | Назначения | Все |

### Полная документация: `http://localhost:8000/docs`

---

## Что НЕ сделано (TODO)

### Backend
- [ ] Добавить `SyncQueue` для офлайн-синхронизации
- [ ] Реализовать conflict management при синхронизации
- [ ] Добавить `InspectionAct` и `CoverLetter` (автогенерация актов)
- [ ] Добавить `WeeklyReport` и `InspectorMonthlyReport`
- [ ] Реализовать push-уведомления (FCM) и email (SMTP)
- [ ] Добавить audit log
- [ ] Написать больше тестов (покрытие >80%)
- [ ] `password_salt` в `RegistrationRequest` — начать использовать (сейчас пустой)
- [ ] Smoke-тесты запускать через Docker (не local TestClient)

### Frontend (веб-интерфейс)
- [ ] Добавить страницу: создание инспекции
- [ ] Реактивный UI индикатор офлайн-статуса сети
- [ ] Dark mode
- [ ] Тесты (Vitest + Testing Library)
- [ ] Performance optimization (virtual scrolling для больших таблиц)
- [ ] Заменить оставшиеся mock-данные в InspectionDetailPage

### Mobile (React Native + Expo)
- [ ] Скейлить проект
- [ ] Экраны: логин, список назначений, чек-листы, фото, статус сети
- [ ] Local SQLite + Sync Engine
- [ ] Camera + image compression

> ⚠️ Mobile: проект переписан на Flutter 3.16+. Файлы в `inspectra_mobile/lib/` отсутствуют — проект пустой.

### DevOps / Production
- [ ] Выбрать VDS (Ubuntu 22.04 LTS, 2CPU, 4GB RAM, 40GB SSD)
- [ ] Купить домен → привязать A-запись
- [ ] Настроить HTTPS (Let's Encrypt)
- [ ] Настроить firewall (ufw)
- [ ] Настроить ежедневные бэкапы PostgreSQL
- [ ] Добавить Prometheus + Grafana monitoring (опционально)

---

## Docker — сервисы

| Сервис | Образ | Порт | Статус |
|--------|-------|------|--------|
| postgres | postgres:15-alpine | :5432 | ✅ Healthy |
| redis | redis:7-alpine | :6379 | ✅ Healthy |
| minio | alpine/minio:RELEASE.2025-10-15T17-29-55Z | :9000/:9001 | ✅ Healthy |
| backend | inspectra-backend (custom) | :8000 | ✅ Running |
| celery-worker | inspectra-celery-worker (custom) | — | ✅ Running |
| celery-beat | inspectra-celery-beat (custom) | — | ✅ Running |
| frontend | inspectra-frontend (custom) | :80 | ✅ Running |

> ⚠️ **После каждого изменения кода — пересобирай контейнеры!**
> `docker compose up -d --build backend` или `docker compose up -d --build frontend`

```bash
# Запустить всё
docker compose up -d --build

# Остановить
docker compose down

# Логи
docker compose logs -f backend
docker compose logs -f frontend

# Создать тестового админа
docker compose exec backend python setup_test_admin.py
```

### Логин для тестов

- **Admin**: см. защищённый менеджер секретов / роль: admin
- **Inspector**: см. защищённый менеджер секретов / роль: inspector

---

## Ссылки на документацию
- `product-spec.md` — полная спецификация продукта
- `architectural-design.md` — архитектура v2.0 (ERD, RBAC, ADR, API contracts)
- `DEPLOY.md` — план деплоя на VDS Ubuntu
- `http://localhost:8000/docs` — Swagger UI (Live)

---

## Git history

```
[Не создано] feat: критические исправления — blacklist, auth, UI improvements
1f58537 feat(users): множественные роли для пользователей
9ee1670 fix(auth): complete auth overhaul — refresh token retry, logout, API protection
```

**Версия**: v1.9 | **Дата**: 6 декабря 2026 | **Фаза**: 1 завершена + критические исправления + редактируемые типы чек-листов
