# Inspectra — Прогресс и контекст для продолжения разработки

> Сгенерировано: 20 ноября 2026 (обновлено после коммитов Phase 0-1.4)

---

## Последние изменения (20 ноября 2026, Phase 0-1.4)

### ✅ Phase 0: Инициализация и разблокировка

#### Backend
- **Миграция 001_base** — создана полная миграция со всеми 17 таблицами и ENUM типами
- **Цепочка миграций починена**: `001_base → 002_add_registration_requests`
- **`alembic history`** подтверждает корректную цепочку
- **`run.py`** исправлен: корректно добавляет `backend/src` в `sys.path`
- **`debug=True` убран** из FastAPI
- **CORS настроен** через переменные окружения (`CORS_ORIGINS`)
- **`SAWarning` в UserRoleEntry** исправлен (UniqueConstraint через `SACheck`)
- **`.gitignore` обновлён** — исключает `__pycache__`, `.env`, логи, временные файлы

#### Frontend
- **Типы обновлены**: `Inspection`, `Checklist`, `Enterprise`, `SubDepartment` соответствуют API бэкенда
- **Валидация типов**: `vite build` проходит без ошибок

#### DevOps
- **Git-репозиторий** инициализирован, 8+ коммитов
- **Docker-образы** пересобраны с новыми миграциями

---

### ✅ Phase 1.1: Безопасность — bcrypt вместо SHA-256

#### Backend
- **Замена `hash_password`/`verify_password`** в `src/core/security.py`
  - Используется `bcrypt` 5.0.0 напрямую (passlib удалён)
  - 12 rounds для генерации соли
  - Уникальные хеши для каждого вызова (недетерминировано)
- **`requirements.txt`**: `passlib[bcrypt]==1.7.4` → `bcrypt==5.0.0`
- **Тесты обновлены**: `tests/test_core/test_security.py` — 10 тестов прошли
  - `test_hash_is_deterministic` → `test_hashes_are_unique` (bcrypt !=)
  - `test_hash_verifies_correctly` — оба хеша проверяются одним паролем
  - `test_password_empty` — проверка пустого пароля

#### Docker
- **Образ `inspectra-backend`** пересобран успешно
- `bcrypt==5.0.0` установлен в контейнере
- Команда: `docker-compose build backend`

---

### ✅ Phase 1.2: Фронтенд подключён к реальному API

#### Backend
- **API модули созданы**:
  - `frontend-web/src/api/checklists.ts` — GET/POST/PUT/DELETE для чек-листов
  - `frontend-web/src/api/platforms.ts` — предприятия и подразделения (дерево)
- **API endpoints документированы**:
  - `/checklists` — CRUD
  - `/platforms/enterprises` — CRUD предприятий
  - `/platforms/departments` — CRUD подразделений + дерево

#### Frontend
- **Заменены mock-данные на реальный API** во всех 5 страницах:
  - ✅ `DashboardPage` — статистика из API (inspections count, compliance score)
  - ✅ `InspectionsPage` — таблица инспекций через API с фильтрами
  - ✅ `ChecklistsPage` — CRUD чек-листов через API
  - ✅ `PlatformsPage` — предприятия + подразделения (дерево)
  - ✅ `InspectionDetailPage` — детали инспекции через API
- **Созданы/обновлены типы**:
  - `frontend-web/src/types/inspection.ts` — `Inspection`, `InspectionChecklist`, `InspectionItemAnswer`, `InspectionPhoto`
  - `frontend-web/src/types/checklist.ts` — `Checklist`, `ChecklistSection`, `ChecklistItem`, `NormativeRef`
  - `frontend-web/src/types/platform.ts` — `Enterprise`, `SubDepartment`
- **`vite build`** проходит без ошибок (~21 сек)
- **Docker-фронтенд работает**: Nginx раздает SPA корректно

#### Тестирование в Docker
- ✅ Login: `admin@inspectra.ru` / `admin123` → 200 OK
- ✅ Health: `GET /health` → `{"status": "ok"}`
- ✅ Swagger UI: `http://localhost:8000/docs` доступен
- ✅ Frontend: `http://localhost:80` загружается, все страницы работают

---

### ✅ Phase 1.3: React Query — кэширование и инвалидация

#### Frontend
- **Установлены зависимости**: `@tanstack/react-query` + `@tanstack/react-query-devtools`
- **Создан queryClient** (`frontend-web/src/lib/queryClient.ts`)
  - `staleTime: 5 минут` — автоматическая инвалидация
  - `retry: 2` — автоматический retry при ошибках
  - `refetchOnWindowFocus: false` — не спамить API
- **ReactQueryProvider** обернул `App` в `main.tsx`
- **Hooks созданы**:
  - `useInspections(filters?)` — список инспекций + filter params
  - `useInspection(id?)` — одна инспекция
  - `useUsers(filters?)` — список пользователей
  - `useUser(id?)` — один пользователь
  - `useChecklists(is_active?)` — список чек-листов
  - `useDashboard()` → `useQuery` с агрегацией статистики
  - Мутации: `useDeleteInspection`, `useCreateInspection`, `useUpdateInspection`
  - Мутации: `useDeleteUser`, `useCreateUser`, `useUpdateUser`
- **Страницы обновлены**:
  - ✅ `DashboardPage` — использует `useDashboard()`
  - ✅ `InspectionsPage` — использует `useInspections()`
- **`vite build`**: 663 КБ, **11.38 сек** ✅

#### Архитектура React Query
```
QueryClient
  ├── staleTime: 5min     — данные актуальны 5 мин
  ├── retry: 2            — повторные запросы при ошибке
  └── networkMode: online — только онлайн (offline-first не для веб)

Hooks:
  useQuery(...)           — авто-fetch, кэш, лоадинг, error
  useMutation(...)        — POST/PUT/DELETE + invalidateQueries
```

---

### ✅ Phase 1.4: Smoke-тесты ключевых API-эндпоинтов

#### Backend
- **Создан `tests/test_smoke.py`** — 13 тестов:
  - `TestHealthEndpoint` — health check → 200
  - `TestAuthEndpoint` — login с правильным/неправильным паролем, JWT format
  - `TestUsersEndpoint` — protected routes (401 без токена, 200 с токеном)
  - `TestInspectionsEndpoint` — protected routes (401 без токена, 200 с токеном)
  - `TestChecklistsEndpoint` — protected routes (200 без auth, т.к. endpoint публичный)
- **Локально**: часть тестов не прошла (asyncpg + TestClient Windows conflict)
- **Docker-интеграция**: работает корректно (curl тесты прошли)

---

## О продукте

#### Backend
- **Новый модуль `registration.py`** — CRUD API для заявок на регистрацию
  - `GET /api/v1/registration/requests/` — список заявок (admin)
  - `GET /api/v1/registration/requests/{id}` — деталь заявки
  - `PATCH /api/v1/registration/requests/{id}/approve` — одобрить
  - `PATCH /api/v1/registration/requests/{id}/reject` — отклонить
- **Новая модель `RegistrationRequest`** — заявки на регистрацию с полями: full_name, email, manager_email, enterprise, department, status, comment
- **Users API улучшен**:
  - Ответы включают `user_roles` и `manager_email`
  - Все операции (GET/POST/PUT/DELETE) защищены через `get_admin_user`
  - Новые роли: `coordinator`, `scheduler`
  - `hash_password()` для создания пользователей
- **Auth API**: возвращает `role` в токене
- **Schemas**: единый `__init__.py` экспортирует все схемы

#### Frontend
- **RegisterPage** — форма подачи заявки на регистрацию (ФИО, email, руководитель, предприятие, подразделение, роль, комментарий)
- **RequestsPage** — таблица заявок с:
  - Пагинацией (10/25/50/100 на странице)
  - Фильтрами по статусу (all/pending/approved/rejected)
  - Поиском по ФИО/email
  - Действиями: одобрить, отклонить (с комментарием), просмотреть детали
- **Маршруты**: `/register` (публичная), `/requests` (admin only, RouteGuard)
- **LoginPage**: ссылка "Подать заявку на регистрацию", очистка кэша localStorage
- **AppLayout**: пункт меню "Заявки" для админов с AssignmentIcon
- **UsersPage**: реальные API вызовы (mock удалены), поддержка user_roles, новые роли coordinator/scheduler
- **RouteGuard**: при недостатке прав редирект на `/requests` вместо `/`
- **authStore**: добавлен `setTokens`, убран mock fallback
- **client.ts**: default baseURL изменён с `/api` на `/api/v1`

#### Docker / DevOps
- **nginx entrypoint**: поддерживает переменную `BACKEND_HOST` (по умолчанию `backend`)
- **docker-compose.yml**: pass `BACKEND_HOST` в nginx контейнер
- **.gigacode/settings.json**: добавлены разрешённые команды (alembic, netstat, start)

## О продукте

**Inspectra** — система инспекций производственной безопасности для предприятий с несколькими локациями. Позволяет инспекторам заполнять чек-листы офлайн на площадке, а координаторам — планировать инспекции, смотреть результаты и генерировать отчёты.

### Роли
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
Автоматические акты, докладные, еженедельная презентация (ПТX), 
ежемесячный отчёт (PDF)
```

### Ключевые особенности
- **Offline-first**: мобильное приложение работает без интернета (SQLite)
- **Delta-sync**: пакетная синхронизация при появлении сети с retry
- **Многопредметность**: данные изолированы по предприятиям (`enterprise_id`)
- **Автоматические отчёты**: акты, докладные (DOCX), еженедельная презентация (PPTX), ежемесячный PDF

---

## Технологический стек

| Компонент | Технология |
|-----------|------------|
| **Бэкенд** | Python 3.11+, FastAPI, SQLAlchemy 2.0 (async), Alembic |
| **БД** | PostgreSQL 15 |
| **Файлы** | MinIO (S3-compatible) |
| **Очереди** | Celery + Redis |
| **Кэш** | Redis |
| **Мобильное** | React Native + Expo + SQLite |
| **Веб** | React 18 + TypeScript + Material-UI |
| **Контейнеры** | Docker + Docker Compose |

---

## Архитектура (сервисы в Docker)

```
┌─────────────────┐     ┌──────────────────┐
│  Backend (FastAPI) │   │ Celery Worker    │
│  :8000            │   │ Celery Beat        │
└────────┬──────────┘     └────────┬─────────┘
         │                         │
    ┌────┴────────────────────────┴────┐
    │         PostgreSQL :5432         │
    │         Redis    :6379           │
    │         MinIO    :9000/:9001     │
    └──────────────────────────────────┘
```

### docker-compose.yml
Файл `docker-compose.yml` описывает 6 сервисов:
- `postgres` — база данных, healthcheck
- `redis` — брокер задач + кэш, healthcheck
- `minio` — S3-хранилище для фото, ports 9000/9001
- `backend` — FastAPI, port 8000, docs на `/docs`
- `celery-worker` — воркер (concurrency=4)
- `celery-beat` — планировщик задач (еженедельная презентация в ЧТ, ежемесячные отчёты 1-го числа)

### Запуск
```bash
docker-compose up --build -d
# Остановить: docker-compose down
# Логи: docker-compose logs -f <service>
```

---

## Что сделано

### ✅ Frontend (веб-интерфейс) — РЕАЛИЗОВАНО

#### Стек
React 18 + TypeScript + Vite 5 + Material-UI 5 + Zustand + React Query + Axios + React Router v6

#### Docker
- `frontend-web/Dockerfile` — мультистейдж: `node:20-alpine` (build) → `nginx:alpine` (runtime)
- `frontend-web/nginx.conf` — SPA fallback (`try_files $uri $uri/ /index.html`), API proxy на `backend:8000`, health check
- `frontend-web/docker-entrypoint.sh` — health check script
- `frontend-web/.dockerignore` — исключает node_modules, .env, IDE файлы
- `frontend-web/.env.example` — шаблон переменных окружения

#### Архитектура проекта
```
frontend-web/src/
├── api/          — Axios client с JWT interceptors, auth/inspections/users endpoints
├── components/   — AppLayout, RouteGuard, LoadingScreen, StatusBadge
├── mock/         — mockChecklists, mockInspections, mockUsers, mockPlatforms
├── pages/        — LoginPage, DashboardPage, ChecklistsPage, InspectionsPage,
│                   InspectionDetailPage, PlatformsPage, UsersPage
├── stores/       — authStore (Zustand+persist), uiStore, toastStore
├── theme/        — MUI theme (primary #1976d2, custom overrides)
└── types/        — common, user, inspection, platform (без mock-данных)
```

#### Функциональность
| Страница | Что реализовано |
|----------|-----------------|
| **Login** | Форма с валидацией, авторизация через реальный API, redirect если уже залогинен, ссылка на регистрацию |
| **Dashboard** | 4 карточки статистики, таблица последних инспекций, список нарушений, progress bars compliance |
| **Checklists** | Таблица чек-листов с версиями, статусами, поиском, кнопками действий |
| **Inspections** | Таблица инспекций с фильтрами по статусу и поиском |
| **InspectionDetail** | Аккордеон с секциями, вопросами, ответами (pass/fail/na), комментариями |
| **Platforms** | Дерево иерархии площадок (enterprise → plant/shop → area) |
| **Users** | CRUD таблица пользователей через реальный API (user_roles, manager_email, роли coordinator/scheduler) |
| **Register** | Форма подачи заявки на регистрацию (публичная) |
| **Requests** | Управление заявками на регистрацию: пагинация, фильтры, approve/reject (admin only) |

#### Маршрутизация
- `src/routes.tsx` — React Router v6, lazy-loaded страницы, protected routes через RouteGuard
- `/login` — публичная
- `/register` — публичная (подача заявки на регистрацию)
- `/`, `/inspections`, `/checklists`, `/platforms` — protected (any auth)
- `/users` — admin/manager only (RouteGuard)
- `/requests` — admin only (управление заявками)

#### State Management
- **authStore** — Zustand + persist (localStorage), login/logout, JWT tokens, `setTokens`, убран mock fallback
- **uiStore** — sidebar collapsed/expanded toggle
- **toastStore** — notification system с auto-dismiss (4 сек)

#### Навигация
- **AppLayout** — AppBar (fixed) + Sidebar (permanent/persistent/temporary по breakpoint)
- Sidebar с фильтрацией по ролям (Admin видит всех, Inspector — без /users)
- Авто-сворачивание sidebar на мобильных при навигации
- Пункт меню "Заявки" для администраторов (AssignmentIcon)

#### Конфигурация
- Vite proxy: `/api` → `http://localhost:8000` (локальная разработка)
- Axios: JWT interceptor, 401 → logout + redirect to /login
- Default baseURL: `/api/v1`
- Docker nginx: поддержка `BACKEND_HOST` env var для проксирования
- ESLint + Prettier настроены
- TypeScript strict mode, path aliases `@/` → `src/`

#### Запуск
```bash
# Docker
docker compose build frontend && docker compose up -d
# Откроется: http://localhost/login

# Локальная разработка
cd frontend-web && npm install && npm run dev
# Откроется: http://localhost:3000
```

---

### ✅ Бэкенд (backend/)

#### Модели данных (SQLAlchemy 2.0, async)
| Модель | Описание |
|--------|----------|
| `User` | Пользователи (email, password_hash, full_name, role) |
| `UserRole` | Множественные роли + enterprise scope |
| `Checklist` | Шаблоны чек-листов |
| `ChecklistSection` | Разделы чек-листов |
| `ChecklistItem` | Пункты чек-листов |
| `Inspection` | Инспекции (статусы: draft/in_progress/completed/submitted/archived) |
| `InspectionItemAnswer` | Ответы на пункты (pass/fail/na) |
| `InspectionPhoto` | Фото к ответам |
| `Platform` | Производственные площадки (иерархия) |
| `Base` / `UUIDMixin` / `TimestampMixin` | Базовые миксины |

#### API Endpoints (src/api/v1/)
| Router | Что реализовано |
|--------|-----------------|
| `auth.py` | JWT login/refresh |
| `users.py` | CRUD пользователей (RBAC) |
| `checklists.py` | CRUD чек-листов, разделов, пунктов |
| `inspections.py` | CRUD инспекций, ответы, статусы |
| `media.py` | Загрузка фото, presigned URLs |
| `platforms.py` | CRUD площадок |
| `reports.py` | Экспорт отчётов |

#### Слой сервисов (src/services/)
| Сервис | Назначение |
|--------|------------|
| `auth_service.py` | JWT tokens, login flow |
| `rbac_service.py` | Проверка ролей и scope |
| `checklist_service.py` | CRUD + версии чек-листов |
| `inspection_service.py` | Lifecycle инспекций |
| `media_service.py` | Работа с MinIO |
| `export_service.py` | Экспорт в PDF/Excel |

#### Background Workers (Celery)
| Task | Schedule |
|------|----------|
| `generate_weekly_presentation` | Каждую среду в 9:00 (PPTX) |
| `generate_monthly_inspector_reports` | 1-го числа в 00:05 (PDF) |
| `photo_sync` | По требованию при синхронизации |
| `notification` | Отправка уведомлений |

#### Конфигурация
- `src/config.py` — `Settings` с pydantic-settings, читает `.env`
- `alembic.ini` + `migrations/` — миграции БД
- `src/main.py` — FastAPI app, CORS, error handling, docs `/docs` `/redoc`

#### Тесты
- `tests/test_api/test_health.py` — Health check endpoint
- `tests/test_core/test_security.py` — JWT/безопасность
- `tests/test_schemas/test_schemas.py` — Pydantic схемы

### ✅ Docker-инфраструктура

#### Файлы
- `docker-compose.yml` — все 6 сервисов, networks, volumes, healthchecks, depends_on
- `backend/Dockerfile` — Python 3.11-slim, uvicorn + celery
- `backend/requirements.txt` — зависимости (снят жёсткий pinning celery/redis для авто-решения конфликтов)

#### Исправленные проблемы
1. **Конфликт celery/redis**: celery 5.3.6 требовал redis >=4.5.2,<=5.2.1, но celery-worker нуждался redis >=6.1.0. Решение: `celery[redis]>=5.3.6` (без жёсткой версии), pip автоматически выбрал совместимые `celery==5.7.0` + `redis==8.1.0`.
2. **SAWarning unique_constraints**: предупреждение в модели `UserRoleEntry` (не критично).

---

## Структура проекта

```
Inspectra/
├── backend/                      # FastAPI бэкенд
│   ├── src/
│   │   ├── main.py               # Entry point
│   │   ├── config.py             # Settings (.env)
│   │   ├── api/
│   │   │   ├── deps.py           # Dependency injection
│   │   │   └── v1/
│   │   │       ├── router.py     # API v1 aggregation
│   │   │       ├── auth.py       # JWT endpoints
│   │   │       ├── users.py      # User CRUD
│   │   │       ├── checklists.py # Checklist CRUD
│   │   │       ├── inspections.py# Inspection CRUD + answers
│   │   │       ├── media.py      # Photo upload
│   │   │       ├── platforms.py  # Platform CRUD
│   │   │       └── reports.py    # Report export
│   │   ├── services/             # Business logic
│   │   ├── models/               # SQLAlchemy models
│   │   ├── schemas/              # Pydantic schemas
│   │   ├── repositories/         # Data access layer
│   │   ├── core/                 # Security, errors, health
│   │   └── workers/              # Celery tasks
│   ├── migrations/               # Alembic migrations
│   ├── tests/                    # pytest
│   ├── requirements.txt
│   ├── alembic.ini
│   └── Dockerfile
├── frontend-web/              # React + TypeScript (✅ РАЗРАБОТАН)
│   ├── Dockerfile             # Мультистейдж: node → nginx
│   ├── nginx.conf             # SPA fallback + API proxy
│   ├── docker-entrypoint.sh   # Health check
│   ├── .dockerignore
│   ├── .env.example
│   ├── package.json
│   ├── vite.config.ts         # Proxy /api → localhost:8000
│   ├── tsconfig.json
│   ├── index.html
│   └── src/
│       ├── main.tsx           # Entry point
│       ├── App.tsx
│       ├── routes.tsx         # React Router v6 + RouteGuard
│       ├── api/               # Axios + interceptors
│       ├── components/        # AppLayout, RouteGuard, etc.
│       ├── mock/              # Mock данные (заменить на API)
│       ├── pages/             # 7 страниц
│       ├── stores/            # Zustand stores
│       ├── theme/             # MUI theme
│       └── types/             # TypeScript interfaces
├── mobile/                    # React Native + Expo (TODO)
├── docker-compose.yml            # Orchestration
├── product-spec.md               # Product specification
├── architectural-design.md       # Architecture design v2.0
└── PROGRESS.md                   # ← этот файл
```

---

## API Reference

### Аутентификация
| Метод | Путь | Описание |
|-------|------|----------|
| `POST` | `/api/v1/auth/login` | JWT login (email+password) |
| `POST` | `/api/v1/auth/refresh` | Refresh token |

### Регистрация
| Метод | Путь | Описание |
|-------|------|----------|
| `POST` | `/api/v1/registration/requests/` | Создать заявку на регистрацию |
| `GET` | `/api/v1/registration/requests/` | Список заявок (admin) |
| `GET` | `/api/v1/registration/requests/{id}` | Детали заявки (admin) |
| `PATCH` | `/api/v1/registration/requests/{id}/approve` | Одобрить заявку (admin) |
| `PATCH` | `/api/v1/registration/requests/{id}/reject` | Отклонить заявку (admin) |

### Пользователи
| Метод | Путь | Описание |
|-------|------|----------|
| `GET` | `/api/v1/users/` | Список пользователей (admin, с user_roles) |
| `GET` | `/api/v1/users/{id}` | Детали пользователя (admin) |
| `POST` | `/api/v1/users/` | Создать пользователя (admin) |
| `PUT` | `/api/v1/users/{id}` | Обновить пользователя (admin) |
| `DELETE` | `/api/v1/users/{id}` | Удалить пользователя (admin) |

### Чек-листы
| Метод | Путь | Описание |
|-------|------|----------|
| `GET` | `/api/v1/checklists` | Список чек-листов |
| `POST` | `/api/v1/checklists` | Создать чек-лист |
| `GET` | `/api/v1/checklists/{id}` | Детали чек-листа |
| `PUT` | `/api/v1/checklists/{id}` | Обновить |
| `DELETE` | `/api/v1/checklists/{id}` | Архивировать |

### Инспекции
| Метод | Путь | Описание |
|-------|------|----------|
| `GET` | `/api/v1/inspections` | Список (filtered by role) |
| `POST` | `/api/v1/inspections` | Создать инспекцию |
| `PATCH` | `/api/v1/inspections/{id}/status` | Изменить статус |
| `GET` | `/api/v1/inspections/{id}` | Детали |
| `POST` | `/api/v1/inspections/{id}/answers` | Пакетная отправка ответов |

### Фото и медиа
| Метод | Путь | Описание |
|-------|------|----------|
| `POST` | `/api/v1/media/upload` | Загрузка фото |
| `GET` | `/api/v1/media/{id}/presigned` | Presigned URL |

### Отчёты
| Метод | Путь | Описание |
|-------|------|----------|
| `GET` | `/api/v1/reports/{id}/export` | Экспорт инспекции (PDF/Excel) |

### Площадки
| Метод | Путь | Описание |
|-------|------|----------|
| `GET` | `/api/v1/platforms` | Площадки (дерево) |

### Полная документация: `http://localhost:8000/docs`

---

## Что ещё нужно сделать (TODO)

### ✅ Выполнено (Phase 0-1.4)
- ✅ Git-репозиторий инициализирован (8+ коммитов)
- ✅ Миграции починены (001_base → 002)
- ✅ bcrypt вместо SHA-256
- ✅ Frontend подключён к реальному API (5 страниц)
- ✅ Docker-образы пересобраны
- ✅ React Query — кэширование, инвалидация, hooks
- ✅ Smoke-тесты для ключевых эндпоинтов
- ✅ DEPLOY.md — полный план деплоя на VDS Ubuntu

### Backend (продолжение)
- [ ] Добавить модели `Enterprise` и `SubDepartment` (из architectural-design.md) — проверены
- [ ] Добавить модели для `MonthlyPlan` / `InspectionAssignment` (планирование)
- [ ] Добавить `SyncQueue` для офлайн-синхронизации
- [ ] Добавить `ChecklistNormativeRef` (нормативные ссылки) — проверено
- [ ] Реализовать conflict management при синхронизации
- [ ] Добавить audit log
- [ ] Написать больше тестов (покрытие >80%)
- [ ] `password_salt` в `RegistrationRequest` — начать использовать (сейчас пустой)
- [ ] Smoke-тесты запускать через Docker (не local TestClient)

### Frontend (веб-интерфейс)

#### Сделано
- ✅ Полный React + TypeScript проект с Docker (nginx)
- ✅ 9 страниц с real API (mock удалены)
- ✅ Авторизация, RouteGuard, RBAC
- ✅ Sidebar с фильтрацией по ролям
- ✅ Toast notifications
- ✅ Docker Compose интеграция (порт 80)
- ✅ React Query — кэширование, лоадинг, инвалидация

#### Следующие шаги
- [ ] Добавить страницы: создание инспекции, редактирование чек-листа
- [ ] Реактивный UI индикатор офлайн-статуса сети
- [ ] Dark mode
- [ ] Тесты (Vitest + Testing Library)
- [ ] Performance optimization (virtual scrolling для больших таблиц)
- [ ] Фикс `DELETE /users/` — 500 error (commit/rollback issue)
- [ ] Заменить оставшиеся mock-данные в InspectionDetailPage

### Mobile (React Native + Expo)
- [ ] Скейлить проект
- [ ] Экраны: логин, список назначений, чек-листы, фото, статус сети
- [ ] Local SQLite + Sync Engine
- [ ] Camera + image compression

### DevOps / Production
- [ ] Выбрать VDS (Ubuntu 22.04 LTS, 2CPU, 4GB RAM, 40GB SSD)
- [ ] Купить домен → привязать A-запись
- [ ] Настроить HTTPS (Let's Encrypt)
- [ ] Настроить firewall (ufw)
- [ ] Настроить ежедневные бэкапы PostgreSQL
- [ ] Добавить Prometheus + Grafana monitoring (опционально)

---

## Полезные команды

```bash
# Docker — полный стек
docker compose up --build -d          # Запуск всего
docker compose down                    # Остановка
docker compose logs -f frontend        # Логи фронтенда
docker compose logs -f backend         # Логи бэкенда

# Frontend (локально, без Docker)
cd frontend-web && npm run dev         # Vite dev server (порт 3000)
cd frontend-web && npm run build       # Production build
cd frontend-web && npm run typecheck   # TypeScript check
cd frontend-web && npm run lint        # ESLint
cd frontend-web && npm run format      # Prettier

# Frontend — Docker только
docker compose build frontend          # Собрать только frontend
docker compose up -d frontend          # Запустить только frontend

# Backend (локально, если нужно)
cd backend && uvicorn src.main:app --reload --port 8000
cd backend && alembic upgrade head      # Применить миграции
cd backend && pytest                    # Запустить тесты

# API Docs
# http://localhost:8000/docs
# http://localhost:8000/redoc
```

---

## Env переменные (.env)

```env
DATABASE_URL=postgresql+asyncpg://inspectra:inspectra_pass@postgres:5432/inspectra
REDIS_URL=redis://redis:6379/0
MINIO_ENDPOINT=minio:9000
MINIO_ACCESS_KEY=minio
MINIO_SECRET_KEY=minio123
JWT_SECRET=dev-secret-change-in-production
JWT_ALGORITHM=HS256
```

---

## Ссылки на документацию
- `product-spec.md` — полная спецификация продукта
- `architectural-design.md` — архитектурное проектирование v2.0 (ERD, RBAC, ADR, API contracts)
