# Inspectra — Системный обзор

> **Версия:** 1.0.0  
> **Дата обновления:** 2026-01-25  
> **Описание:** B2B SaaS-платформа для управления промышленной безопасностью — инспекции, чек-листы, контроль нарушений, отчётность.

---

## 1. Архитектура системы

```
┌─────────────────────────────────────────────────────────────────┐
│                        Инфраструктура (Docker)                  │
├───────────┬──────────┬─────────┬──────────┬──────────┬─────────┤
│  Nginx    │  Backend │  Celery │  Celery  │  React   │  Vite   │
│  :80      │  :8000   │  Worker │  Beat    │  Prod    │  :5173  │
│  (static) │  (FastAPI)│ (async) │ (scheduler)│ (SPA)   │ (dev)   │
└─────┬─────┴────┬─────┴────┬───┴────┬─────┴────┬─────┴────┬─────┘
      │          │          │        │          │          │
      └──────────┴──────────┴────────┴──────────┴──────────┘
                      │
    ┌─────────────────┼─────────────────┐
    │                 │                 │
┌───▼────┐    ┌──────▼──────┐   ┌──────▼──────┐
│PostgreSQL│    │    Redis    │   │    MinIO    │
│  :5432   │    │    :6379    │   │   :9000/:9001│
│  (inspectra)│  │ (broker +   │   │  (S3 fotos) │
│            │    │  celery)   │   │             │
└──────────┘    └─────────────┘   └─────────────┘
```

**Ключевые компоненты:**

| Компонент | Технология | Назначение |
|-----------|-----------|-----------|
| Backend API | FastAPI (Python 3.11+) | REST API, бизнес-логика |
| Frontend | React 18 + TypeScript + Vite | SPA UI |
| UI Framework | Material UI 5 | Компоненты, тема |
| State Store | Zustand (auth, UI, toast) | Клиентское состояние |
| Data Fetching | TanStack React Query v5 | Кэширование, запросы |
| Маршрутизация | React Router DOM v6 | Роутинг страниц |
| Валидация форм | React Hook Form + Zod | Схемы валидации |
| База данных | PostgreSQL 15 | Persist data |
| ORM | SQLAlchemy 2.0 (async) | Асинхронные запросы |
| Миграции | Alembic | Схема БД |
| Очередь задач | Celery + Redis | Асинхронные задачи |
| Планировщик | Celery Beat | Cron-задачи |
| Хранилище файлов | MinIO (S3) | Фото инспекций |
| JWT Auth | python-jose + bcrypt | Аутентификация |
| CORS | FastAPI CORSMiddleware | Кросс-доменные запросы |

---

## 2. Backend

### 2.1 Структура

```
backend/src/
├── main.py                    # FastAPI app, middleware, error handlers
├── config.py                  # Settings (pydantic_settings, .env)
├── core/
│   ├── constants.py           # Enum: UserRole, ChecklistType, InspectionStatus, AnswerStatus, NAType
│   ├── errors.py              # APIError (код, сообщение, http_status)
│   ├── health.py              # GET /health
│   ├── security.py            # bcrypt hash/verify, JWT create token
│   ├── dependencies.py        # get_db (AsyncSession), engine, async_session_factory
│   └── token_blacklist.py     # In-memory blacklist, periodic_cleanup (300s)
├── api/
│   ├── deps.py                # get_current_user (HTTPBearer), require_role, require_any_role
│   └── v1/
│       ├── router.py          # APIRouter(prefix="/api/v1")
│       ├── auth.py            # POST /auth/login, /refresh, /logout
│       ├── users.py           # CRUD /users
│       ├── checklists.py      # CRUD /checklists, /safety-rules
│       ├── inspections.py     # CRUD /inspections, /assignments, /plans, /enterprises, /departments
│       ├── media.py           # POST /media/upload, /presigned, GET /answer/{id}/photos
│       ├── platforms.py       # CRUD /platforms/enterprises, /departments
│       ├── reports.py         # GET /reports/weekly, /reports/monthly/inspector, /reports/dashboard/summary
│       └── registration.py    # POST /registration/request, GET/PATCH/DELETE /registration/requests
├── models/
│   ├── base.py                # Base, UUIDMixin, TimestampMixin, pg_enum
│   ├── user.py                # User, UserRoleEntry
│   ├── inspection.py          # Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
│   │                           #   InspectionAssignment, MonthlyPlan, MonthlyPlanItem,
│   │                           #   Enterprise, SubDepartment
│   ├── checklist.py           # Checklist, ChecklistSection, ChecklistItem,
│   │                           #   ChecklistNormativeRef, ChecklistItemFlags, ChecklistItemTimeEstimate,
│   │                           #   GlobalSafetyRule
│   └── registration_request.py # RegistrationRequest
├── schemas/
│   ├── base.py
│   ├── auth.py                # LoginRequest, TokenResponse, RefreshRequest, LogoutRequest
│   ├── user.py                # UserCreate, UserOut, UserUpdate, UserRoleOut, UserListResponse
│   ├── checklist.py           # ChecklistCreate/Update/Out, Section/Item/Flag/Time/NormativeRef
│   ├── inspection.py          # InspectionCreate/Update/Out, AnswerCreate/Out, PhotoOut,
│   │                           #   AssignmentCreate/Update/Out, PlanCreate/Out, Enterprise/Dept schemas
│   ├── media.py               # PhotoUploadRequest, PhotoPresignedRequest
│   └── registration_request.py # RegistrationRequestCreate/Out/Update/Reject/ListResponse
├── services/                  # (заглушки: checklist_service, inspection_service, export_service,
│                               #   media_service, rbac_service, auth_service)
├── workers/
│   ├── app.py                 # Celery app, beat schedule
│   ├── report_gen.py          # generate_weekly_presentation, generate_monthly_inspector_reports
│   ├── notification.py        # (заглушка)
│   └── photo_sync.py          # (заглушка)
└── repositories/              # (заглушки: base, checklist, inspection, photo, platform, user)
```

### 2.2 API Endpoints

#### Auth (prefix: `/api/v1/auth`)
| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| POST | `/auth/login` | Email + password → access_token + refresh_token | Public |
| POST | `/auth/refresh` | Refresh token → new tokens (rotation: old → blacklist) | Public |
| POST | `/auth/logout` | Invalidate refresh token (blacklist) | Public |

#### Users (prefix: `/api/v1/users`)
| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| GET | `/users/` | List all users (paginated) | admin |
| GET | `/users/{id}` | Get user by ID | admin |
| POST | `/users/` | Create user | admin |
| PUT | `/users/{id}` | Update user (full_name, email, manager_email, is_active, roles) | admin |
| DELETE | `/users/{id}` | Delete user | admin |

#### Checklists (prefix: `/api/v1/checklists`)
| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| GET | `/checklists/` | List active checklists (paginated) | any |
| GET | `/checklists/{id}` | Get full checklist with sections/items/normative_refs/flags | any |
| POST | `/checklists/` | Create checklist with sections & items | any |
| PUT | `/checklists/{id}` | Update checklist | any |
| DELETE | `/checklists/{id}` | Delete checklist | any |
| POST | `/checklists/{id}/sections` | Add section to checklist | any |
| POST | `/checklists/sections/{id}/items` | Add item to section | any |
| GET | `/checklists/safety-rules` | List global safety rules | any |
| GET | `/checklists/safety-rules/{id}` | Get safety rule | any |
| POST | `/checklists/safety-rules` | Create safety rule | any |
| PUT | `/checklists/safety-rules/{id}` | Update safety rule | any |
| DELETE | `/checklists/safety-rules/{id}` | Delete safety rule | any |

#### Inspections (prefix: `/api/v1/inspections`)
| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| GET | `/inspections/` | List inspections (filters: status, enterprise_id, inspector_id) | any |
| GET | `/inspections/{id}` | Get inspection detail | any |
| POST | `/inspections/` | Create inspection (draft) | any |
| PATCH | `/inspections/{id}` | Update inspection | any |
| POST | `/inspections/{id}/start` | Start inspection → in_progress | any |
| POST | `/inspections/{id}/complete` | Complete inspection → completed | any |
| POST | `/inspections/{id}/sync` | Batch sync answers from mobile/offline | any |
| GET | `/inspections/assignments/` | List assignments (filters: month, year, inspector_id) | any |
| POST | `/inspections/assignments/` | Create assignment | any |
| PATCH | `/inspections/assignments/{id}` | Update assignment | any |
| DELETE | `/inspections/assignments/{id}` | Delete assignment | any |
| GET | `/inspections/plans/` | List monthly plans | any |
| POST | `/inspections/plans/` | Create monthly plan | any |
| GET | `/inspections/enterprises/` | List enterprises | any |
| POST | `/inspections/enterprises/` | Create enterprise | any |
| GET | `/inspections/departments/` | List departments (filter: enterprise_id) | any |
| POST | `/inspections/departments/` | Create department | any |

#### Platforms (prefix: `/api/v1/platforms`)
| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| GET | `/platforms/enterprises/` | List enterprises | any |
| GET | `/platforms/enterprises/{id}` | Get enterprise | any |
| POST | `/platforms/enterprises/` | Create enterprise | any |
| PUT | `/platforms/enterprises/{id}` | Update enterprise | any |
| GET | `/platforms/departments/` | List departments (filter: enterprise_id) | any |
| GET | `/platforms/departments/tree` | Department hierarchy tree | any |
| POST | `/platforms/departments/` | Create department | any |

#### Media (prefix: `/api/v1/media`)
| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| POST | `/media/upload` | Upload photo to answer (multipart/form-data) | any |
| POST | `/media/presigned` | Get presigned URL for MinIO upload (body: answer_id, file_name, mime_type) | any |
| GET | `/media/answer/{id}/photos` | Get all photos for answer | any |
| GET | `/media/{id}/content` | Скачать/отобразить файл фото через backend (proxy в MinIO) | any |
| DELETE | `/media/{id}` | Удалить фото (БД + MinIO) | any |

> **Доступ к фото**: изображения отдаются через backend (`/media/{id}/content`) с JWT-авторизацией,
> без публичного доступа к MinIO и CORS. Проверка прав выполняется по инспекции (primary/secondary
> inspector, а также роли admin/coordinator/scheduler).
>
> **Настройки MinIO** (`backend/src/config.py`): `MINIO_ENDPOINT`, `MINIO_PUBLIC_ENDPOINT`
> (публичный адрес для хранения `file_url`), `MINIO_SECURE`, `MINIO_BUCKET` (по умолчанию `inspectra`).

> **Фото к пунктам чек-листа**: ответ на пункт (`InspectionItemAnswer`) хранит фото (`InspectionPhoto`).
> При сохранении ответов `POST /inspections/checklists/{id}/answers` в ответе возвращается
> `answer_ids` (соответствие `checklist_item_id → answer_id`) — это нужно клиенту, чтобы прикрепить
> фото к только что сохранённому ответу. Обязательность фото контролируется флагами пункта
> `photo_required_yes` / `photo_required_no` и статусом ответа (`fail` требует фото); при отсутствии
> фото в `warnings` попадает «Не прикреплено фото к обязательным пунктам».

#### Reports (prefix: `/api/v1/reports`)
| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| GET | `/reports/weekly/{week_start}` | Weekly report (Mon–Sun) | any |
| GET | `/reports/monthly/inspector/{id}` | Inspector monthly report | any |
| GET | `/reports/dashboard/summary` | Dashboard summary stats | any |

#### Registration (prefix: `/api/v1/registration`)
| Method | Endpoint | Description | Auth |
|--------|----------|-------------|------|
| POST | `/registration/request` | Create registration request (new user) | Public |
| GET | `/registration/requests` | List requests (paginated, filter by status) | admin |
| GET | `/registration/requests/{id}` | Get request detail | admin |
| PATCH | `/registration/requests/{id}/approve` | Approve → creates User with role=inspector | admin |
| PATCH | `/registration/requests/{id}/reject` | Reject with reason | admin |
| DELETE | `/registration/requests/{id}` | Delete request | admin |

#### Health
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/health` | Health check (returns `{"status": "ok"}`) |

### 2.3 Models (База данных)

```
User ──1:0── UserRoleEntry (user_id, role, enterprise_id)
         └─1:0── RegistrationRequest (status: pending|approved|rejected)

Inspection ──1:0── InspectionAssignment (inspector, checklist_type, month/year)
              ──1:0── MonthlyPlan ──1:0── MonthlyPlanItem (checklist_type, planned_count)

Inspection ──1:0── InspectionChecklist (checklist_type, status)
                ──1:0── InspectionItemAnswer (status: pass|fail|na, na_subtype, is_offline)
                             ──1:0── InspectionPhoto (file_url, latitude, longitude)

Enterprise ──1:0── SubDepartment (parent_id, self-referencing tree)

Checklist ──1:0── ChecklistSection ──1:0── ChecklistItem
                                       ──1:0── ChecklistNormativeRef
                                       ──1:0── ChecklistItemFlags
                                       ──1:0── ChecklistItemTimeEstimate

GlobalSafetyRule (code unique, stop_work, gross_violation)
```

**Enums:**
- `UserRole`: ADMIN, INSPECTOR, COORDINATOR, SCHEDULER
- `ChecklistType`: repair, hot_work, work_at_height, gas_dangerous, earth_work, lifting, electrical, workspace
- `InspectionStatus`: DRAFT, IN_PROGRESS, COMPLETED, SUBMITTED, ARCHIVED
- `AnswerStatus`: PASS, FAIL, NA
- `NAType`: NOT_REQUIRED, NO_DATA

### 2.4 Безопасность

| Механизм | Реализация |
|----------|-----------|
| Пароли | bcrypt (12 rounds) |
| Access Token | JWT, HS256, 15 min expiry |
| Refresh Token | JWT, HS256, 7 days expiry |
| Rotation | Старый refresh-токен добавляется в blacklist при рефреше |
| Blacklist | In-memory `TokenBlacklist`, periodic_cleanup каждые 300s. При рестарте — очищается |
| Авторизация | `get_current_user` — HTTPBearer, декодирует JWT, проверяет blacklist |
| Roles | `require_role`, `require_any_role` — проверка ролей в JWT payload |
| CORS | `field_validator` для CORS_ORIGINS — строка или список из .env |

### 2.5 Celery Tasks

| Task | Schedule | Описание |
|------|----------|----------|
| `generate_weekly_presentation` | Чт 9:00 | Еженедельная презентация |
| `generate_monthly_inspector_reports` | 1-го числа 00:05 | Ежемесячные отчёты инспекторов |

### 2.6 Зависимости Backend

```
# Основные
fastapi>=0.110.0
uvicorn[standard]>=0.29.0
sqlalchemy>=2.0.0
asyncpg>=0.29.0
alembic>=1.13.0
pydantic>=2.0
pydantic-settings>=2.0
python-jose[cryptography]>=3.3.0
bcrypt>=4.0.0
minio>=7.2.0
celery[redis]>=5.3.0
python-multipart>=0.0.9
```

---

## 3. Frontend

### 3.1 Структура

```
frontend-web/src/
├── main.tsx                   # Entry: React + QueryProvider
├── App.tsx                    # BrowserRouter + Routes
├── routes.tsx                 # All route definitions (public + protected)
├── api/
│   ├── client.ts              # Axios instance, JWT interceptor, refresh retry queue
│   ├── auth.ts                # login, refreshToken, logout
│   ├── users.ts               # getUsers, getUserById, createUser, updateUser, deleteUser
│   ├── checklists.ts          # CRUD checklists + safety-rules
│   ├── inspections.ts         # CRUD inspections
│   ├── platforms.ts           # (заглушка)
│   └── registration.ts        # (заглушка)
├── stores/
│   ├── authStore.ts           # Zustand: user, tokens, login/logout, localStorage persistence
│   ├── uiStore.ts             # Zustand: sidebarCollapsed toggle
│   └── toastStore.ts          # Zustand: addToast (auto-remove after duration)
├── components/
│   ├── AppLayout.tsx          # Sidebar + AppBar + MUI theme, role-based nav items
│   ├── RouteGuard.tsx         # Auth check + role check + loading state
│   ├── LoadingScreen.tsx      # Circular loading indicator
│   ├── StatusBadge.tsx        # Chip badge for inspection status
│   └── ReactQueryProvider.tsx # QueryClientProvider + Devtools in dev
├── hooks/
│   ├── useDashboard.ts        # Dashboard stats from inspections (computed client-side)
│   ├── useInspections.ts      # (заглушка)
│   ├── useChecklists.ts       # (заглушка)
│   └── useUsers.ts            # (заглушка)
├── pages/
│   ├── LoginPage.tsx          # Email/password form + Zod validation
│   ├── RegisterPage.tsx       # Registration request form
│   ├── DashboardPage.tsx      # Stat cards + recent inspections table
│   ├── InspectionsPage.tsx    # Table + search + status filter
│   ├── InspectionDetailPage.tsx # (заглушка)
│   ├── ChecklistsPage.tsx     # Table + search + CRUD actions
│   ├── ChecklistEditorPage.tsx  # (заглушка)
│   ├── PlatformsPage.tsx      # (заглушка)
│   ├── SafetyRulesPage.tsx    # (заглушка)
│   ├── UsersPage.tsx          # User CRUD table with dialog editing
│   └── RequestsPage.tsx       # Registration requests CRUD (admin)
├── types/
│   ├── common.ts              # BaseEntity { id, created_at, updated_at }
│   ├── user.ts                # User, AuthTokens, LoginCredentials, LoginResponse
│   ├── checklist.ts           # Checklist, ChecklistSection, ChecklistItem, GlobalSafetyRule, etc.
│   ├── inspection.ts          # Inspection, InspectionChecklist, InspectionItemAnswer, etc.
│   └── platform.ts            # (заглушка)
├── theme/
│   └── index.ts               # MUI theme config
├── lib/
│   └── queryClient.ts         # QueryClient: staleTime=5min, retry=2
├── mock/
│   ├── inspection.ts          # Mock data for inspections
│   ├── platform.ts            # Mock data for platforms
│   └── user.ts                # Mock data for users
├── vite.config.ts
├── tsconfig.json
└── index.html
```

### 3.2 Роуты

| Path | Component | Auth | Role |
|------|-----------|------|------|
| `/login` | LoginPage | Public | — |
| `/register` | RegisterPage | Public | — |
| `/` | DashboardPage | Required | any |
| `/inspections` | InspectionsPage | Required | any |
| `/inspections/:id` | InspectionDetailPage | Required | any |
| `/checklists` | ChecklistsPage (tabs: checklists + safety-rules) | Required | any |
| `/checklists/new` | ChecklistEditorPage | Required | any |
| `/checklists/:id/edit` | ChecklistEditorPage | Required | any |
| `/checklists/:id` | ChecklistEditorPage | Required | any |
| `/organizations` | OrganizationsPage | Required | any |
| `/users` | UsersPage | Required | admin |
| `/settings` | SettingsPage | Required | admin |
| `/plans` | PlansPage | Required | any |
| `/assignments` | AssignmentsPage | Required | any |
| `/mobile-app` | MobileAppPage | Required | any |
| `/profile` | ProfilePage | Required | any |
| `*` | Navigate → `/` | — | — |

> ⚠️ `/safety-rules` удалён. Теперь это вкладка "Ключевые правила" в `/checklists`.

### 3.3 State Management

| Store | Library | State |
|-------|---------|-------|
| `authStore` | Zustand | `user`, `accessToken`, `refreshToken`, `isAuthenticated`, `isLoading`, `error`. Синхронное чтение из localStorage при инициализации, `saveToStorage()` при каждом изменении. **Проверка TTL токена** при загрузке — если access token истёк, сессия сбрасывается. |
| `uiStore` | Zustand | `sidebarCollapsed` (toggle). |
| `toastStore` | Zustand | `toasts[]`, auto-remove after duration. |

### 3.4 API Client

```
Axios instance:
  baseURL: VITE_API_BASE_URL || '/api/v1'
  timeout: 15000ms
  
Request interceptor:
  → Add Bearer token from authStore
  
Response interceptor (401 retry):
  → 401 + not retry → call refresh token
  → If refresh success → retry original request with new token
  → If refresh fails → logout + redirect to /login
  → Concurrent refresh → queue requests, resolve after refresh
```

### 3.5 Зависимости Frontend

```json
{
  "dependencies": {
    "@tanstack/react-query": "^5.108.2",
    "@tanstack/react-query-devtools": "^5.108.2",
    "@emotion/react": "^11.14.0",
    "@emotion/styled": "^11.14.1",
    "@mui/icons-material": "^5.16.12",
    "@mui/material": "^5.16.12",
    "@mui/x-data-grid": "^7.22.1",
    "@hookform/resolvers": "^3.9.1",
    "axios": "^1.7.7",
    "react": "^18.3.1",
    "react-dom": "^18.3.1",
    "react-hook-form": "^7.53.1",
    "react-router-dom": "^6.28.0",
    "zod": "^3.23.8",
    "zustand": "^5.0.1"
  },
  "devDependencies": {
    "typescript": "^5.6.3",
    "vite": "^5.4.11",
    "@vitejs/plugin-react": "^4.3.4"
  }
}
```

---

## 4. Доменная модель

### 4.1 Основные сущности

```
┌──────────────────────────────────────────────────────────┐
│                    Предприятие (Enterprise)               │
│  name, address, is_active, coordinator_id                │
│  ──1:0 Подразделения (SubDepartment) [дерево]             │
└──────────────────────────────────────────────────────────┘
                          │
┌─────────────────────────┼─────────────────────────────────┐
│                         │                                 │
│  ┌─────────────────────▼─────────────────────────────┐   │
│  │              Пользователь (User)                   │   │
│  │  email, password_hash, full_name, manager_email    │   │
│  │  is_active, created_at, updated_at                 │   │
│  │  ──1:0 Роли (UserRoleEntry)                        │   │
│  │     user_id, role, enterprise_id                   │   │
│  └───────────────────────────────────────────────────┘   │
│                                                         │
│  Роли: admin, inspector, coordinator, scheduler          │
└──────────────────────────────────────────────────────────┘
                          │
                    ┌─────┴─────────────┐
                    │                   │
        ┌───────────▼─────────┐ ┌──────▼──────────────────┐
        │    Инспекция         │ │    Заявка на регистрацию  │
        │    (Inspection)      │ │    (RegistrationRequest) │
        │ enterprise_id        │ │  full_name, email        │
        │ primary_inspector_id │ │  password_hash           │
        │ status: draft|       │ │  status: pending|        │
        │   in_progress|       │ │   approved|rejected      │
        │   completed|         │ └─────────────────────────┘
        │   submitted|         │          │
        │   archived           │     ┌────┴────┐
        │                      │     │         │
        │  ──1:0 Checklist types │  approved  rejected
        │  ──1:0 Assignments   │  (create User) (reject)
        │  ──1:0 Checklists    │
        │     (InspectionChecklist)
        └──────────────────────┘
                    │
            ┌───────▼────────┐
            │  Answer (item)  │
            │  status: pass|  │
            │   fail|na       │
            │  na_subtype     │
            │  comment        │
            │  is_offline     │
            │  ──1:0 Photos   │
            │     (latitude,  │
            │      longitude) │
            └────────────────┘
```

### 4.2 Шаблоны чек-листов

```
Checklist (type: repair|hot_work|...)
  ──1:0 Section (order_index)
       ──1:0 Item (question, category, order_index)
            ──1:0 NormativeRef (doc, clause, text)
            ──1:0 Flags (stop_work, gross_violation,
                       photo_required_yes/no, allow_na,
                       safety_rule_id)
            ──1:0 TimeEstimate (estimated_seconds, weight)

GlobalSafetyRule (code unique, name, description,
                  order_index, is_active)
```

### 4.3 Жизненный цикл инспекции

```
DRAFT ──start──▶ IN_PROGRESS ──complete──▶ COMPLETED
  │                │                        │
  │                │                  (submit)
  │                └─────────────────────────▶ SUBMITTED
  │                                        (archived)
  └───────────────────────────────────────────▶ ARCHIVED
```

### 4.4 Жизненный цикл регистрации

```
                    ┌──────────────┐
                    │   NEW USER   │
                    │  POST /request│
                    └───────┬──────┘
                            │
                    ┌───────▼───────┐
               ┌────│    PENDING   │────┐
               │    └───────┬──────┘    │
               │            │           │
      approve │            │ reject    │ delete
               │            ▼           │
      ┌────────┘   ┌──────────┐   ┌────┴─────┐
      │            │ APPROVED │   │ REJECTED │
      │            │ (User    │   │ (reason) │
      │            │  created)│   └──────────┘
      │            └──────────┘
      │                 │
      │           Auto-login,
      │           role=inspector
      │           (tokens returned)
      ▼
  (New user logs in normally)
```

---

## 5. Текущий этап разработки

### ✅ Реализовано

#### Backend
- [x] **FastAPI** с документацией Swagger (`/docs`) и ReDoc (`/redoc`)
- [x] **PostgreSQL 15** + async SQLAlchemy + Alembic миграции (001, 002, 003)
- [x] **Redis 7** — брокер Celery
- [x] **MinIO** — S3-совместимое хранилище для файлов
- [x] **JWT-аутентификация** — login, refresh, logout с rotation
- [x] **Token blacklist** — in-memory, periodic_cleanup
- [x] **BCrypt 12 rounds** для хеширования паролей
- [x] **CORS** с валидацией (строка/список)
- [x] **Ролевая модель** — User + UserRoleEntry (многие-ко-многим через enterprise_id)
- [x] **Система регистрации** — заявки, одобрение/отклонение (admin)
- [x] **CRUD пользователей** — только admin
- [x] **CRUD чек-листов** — шаблоны с секциями, пунктами, нормативными ссылками, флагами, time estimate
- [x] **Глобальные правила безопасности** — CRUD, связь с пунктами
- [x] **CRUD инспекций** — создание, старт, завершение, batch sync
- [x] **Assignment & Monthly Plans** — назначение инспекций, месячные планы
- [x] **Enterprises & Departments** — предприятие + дерево подразделений
- [x] **Media** — загрузка фото, presigned URL, список фото по ответу
- [x] **Reports** — weekly, monthly inspector, dashboard summary
- [x] **Celery + Beat** — еженедельная презентация, ежемесячные отчёты
- [x] **Global error handling** — APIError + Exception handler
- [x] **Docker Compose** — полная инстанция (7 сервисов)

#### Frontend
- [x] **React 18 + TypeScript + Vite** — сборка, dev-сервер
- [x] **Material UI 5** — полная тема, компоненты
- [x] **React Router v6** — роуты с RouteGuard
- [x] **Auth flow** — login, logout, localStorage persistence (authStore)
- [x] **Axios interceptor** — auto-refresh при 401, retry queue
- [x] **React Query v5** — кэширование, staleTime=5min
- [x] **Зарегистрированные страницы:**
  - [x] Login (Zod validation, MUI)
  - [x] Register (registration request form)
  - [x] Dashboard (stat cards, recent inspections, status distribution)
  - [x] Inspections (table, search, status filter)
  - [x] Checklists (table, search, CRUD)
  - [x] Users (table, dialog editing, search)
  - [x] Requests (registration requests admin panel)
- [x] **AppLayout** — sidebar с ролевым доступом, collapsed state
- [x] **Toast notifications** — auto-remove after duration
- [x] **LoadingScreen** — loading state for RouteGuard
- [x] **Mock data** — для разработок

#### TBD (заглушки / не реализовано)
- [ ] **Backend services** — файлы services/ пустые/заглушки
- [ ] **Backend repositories** — файлы repositories/ пустые/заглушки
- [ ] **Backend workers** — notification.py, photo_sync.py — заглушки
- [ ] **Frontend hooks** — useInspections, useChecklists, useUsers — заглушки
- [ ] **Frontend pages** — InspectionDetailPage, ChecklistEditorPage — заглушки
- [ ] **Frontend API** — platforms.ts, registration.ts — заглушки
- [ ] **Real MinIO upload** — presigned URL заглушка, upload временно в /tmp
- [ ] **Reports** — weekly/monthly endpoints работают, но данные не агрегируются сложным образом
- [ ] **Mobile/offline mode** — is_offline flag есть, но PWA/кэширование не реализовано
- [x] **Mobile app (Flutter)** — офлайн-первый каркас реализован: auth, создание
  инспекции, заполнение чек-листов, фото со штампом даты/времени/геометки,
  очередь синхронизации (Drift). Осталось: биометрия, регистрация, background sync

### 📋 В планах

1. **Реализация заглушек** — services, repositories, workers, frontend hooks/pages
2. **Реальная загрузка в MinIO** — заменить заглушки на реальный S3 upload/presigned
3. **PWA / offline-first** — кэширование инспекций на устройстве, sync при онлайн
4. **Email уведомления** — workers/notification
5. **Экспорт отчётов** — PDF/Excel генерация через workers/report_gen
6. **Рефакторинг React.lazy** — пока используется обычные imports (был баг с пустыми страницами), вернуть Suspense позже
7. **Unit/E2E тесты** — отсутствуют
8. **CI/CD pipeline** — GitHub Actions / GitLab CI
9. **HTTPS / Let's Encrypt** — план есть в DEPLOY.md, не настроено
10. **Бэкапы PostgreSQL** — скрипт есть в DEPLOY.md, не настроено
11. **Мониторинг** — Prometheus + Grafana в планах (DEPLOY.md)

---

## 6. Известные ограничения и риски

| # | Проблема | Детали | Статус |
|---|----------|--------|--------|
| 1 | **Token blacklist in-memory** | При рестарте backend все blacklist-токены теряются. В production с горизонтальным масштабированием — не работает | 🔴 HIGH |
| 2 | **CORS field_validator на строку** | Если CORS_ORIGINS придёт как строка в .env — parse работает, но это скрытое поведение | 🟡 MEDIUM |
| 3 | **authStore persist bug (was)** | Был infinite loop с zustand/middleware persist. Исправлено: ручное localStorage чтение/запись | ✅ Fixed |
| 4 | **MissingGreenlet error (was)** | Был при `db.refresh()` после commit в async SQLAlchemy. Исправлено: отдельный DB call (`_get_user_with_roles`) | ✅ Fixed |
| 5 | **UsersPage dialog bug (was)** | Пустые диалоги при редактировании. Исправлено: `key={openDialog}`, `editingUserIdRef`, явные id | ✅ Fixed |
| 6 | **MinIO upload заглушка** | Фото сохраняются в `/tmp/photos/...` вместо реального S3 | 🟡 MEDIUM |
| 7 | **No database-level tenant isolation** | enterprise_id есть в модели, но нет enforcement на уровне API — инспектор может увидеть чужие данные | 🔴 HIGH |
| 8 | **No rate limiting** | Нет throttle на login/registration | 🟡 MEDIUM |
| 9 | **JWT secret in .env (shared)** | Secret из docker-compose.yml хардкодится | 🟡 MEDIUM |
| 10 | **No input validation on bulk endpoints** | `/inspections/{id}/sync` принимает bulk answers без лимита | 🟡 MEDIUM |
| 11 | **No soft delete** | Users, checklists удаляются физически через `db.delete()` | 🟢 LOW |
| 12 | **No audit log** | Нет истории изменений пользователей, инспекций | 🟢 LOW |
| 13 | **Alembic versions** | 3 миграции: 001 (base), 002 (registration_requests), 003 (safety_rules_flags). Модель неполная — отсутствуют миграции для Enterprise, SubDepartment, InspectionAssignment, MonthlyPlan | 🔴 HIGH |
| 14 | **Models not in __init__.py** | `models/__init__.py` экспортирует только User, UserRoleEntry, RegistrationRequest. Остальные (Inspection, Checklist и т.д.) не экспортированы, alembic может не найти | 🔴 HIGH |
| 15 | **Backend services/empty** | Файлы services/ и repositories/ — заглушки/пустые | 🟡 MEDIUM |
| 16 | **No tests** | Есть skeleton `tests/` — test_health.py, test_security.py, test_schemas.py, но покрытие минимальное | 🟡 MEDIUM |
| 17 | **Duplicate enterprise endpoints** | `/inspections/enterprises/` и `/platforms/enterprises/` — дублируют один и тот же ресурс | 🟢 LOW |

---

## 7. Конфигурация и окружение

### 7.1 Environment Variables (.env / docker-compose.yml)

| Переменная | Описание | Default |
|------------|----------|---------|
| `DATABASE_URL` | PostgreSQL connection (asyncpg) | `postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra` |
| `REDIS_URL` | Redis для Celery | `redis://localhost:6379/0` |
| `MINIO_ENDPOINT` | MinIO адрес | `localhost:9000` |
| `MINIO_ACCESS_KEY` | MinIO access key | `minio` |
| `MINIO_SECRET_KEY` | MinIO secret key | `minio123` |
| `JWT_SECRET` | JWT signing key | production key в docker-compose (см. GIGACODE.md) |
| `JWT_ALGORITHM` | JWT алгоритм | `HS256` |
| `JWT_ACCESS_TOKEN_MINUTES` | TTL access token | `15` |
| `JWT_REFRESH_TOKEN_DAYS` | TTL refresh token | `7` |
| `CORS_ORIGINS` | List or comma-separated string | `"http://localhost,http://localhost:5173,http://localhost:3000"` |
| `API_PORT` | Backend port | `8000` |
| `DEBUG` | Debug mode | `false` |
| `BACKEND_HOST` | Frontend nginx target | `backend` |

### 7.2 Docker Compose Services

| Service | Port(s) | Healthcheck | Depends On |
|---------|---------|-------------|------------|
| postgres | 5432 | pg_isready | — |
| redis | 6379 | redis-cli ping | — |
| minio | 9000, 9001 | wget /minio/health/live | — |
| backend | 8000 | — | postgres, redis, minio |
| celery-worker | — | — | backend, redis, postgres |
| celery-beat | — | — | redis |
| frontend | 80 | — | backend |

### 7.3 Ноды и порты локальной разработки

| Сервис | Порт | URL |
|--------|------|-----|
| Frontend (dev) | 5173 | http://localhost:5173 |
| Backend (dev) | 8000 | http://localhost:8000 |
| Swagger UI | 8000 | http://localhost:8000/docs |
| ReDoc | 8000 | http://localhost:8000/redoc |
| PostgreSQL | 5432 | psql -U inspectra -d inspectra |
| Redis | 6379 | redis-cli -h localhost |
| MinIO API | 9000 | http://localhost:9000 |
| MinIO Console | 9001 | http://localhost:9001 (minio/minio123) |
| Frontend (prod/nginx) | 80 | http://localhost |

---

## 8. Миграции

| Версия | Описание | Файл |
|--------|----------|------|
| 001 | Base schema — User, UserRoleEntry, Inspection, Checklist, Photo, Assignment, Plan, GlobalSafetyRule | `001_base.py` |
| 002 | Registration requests table | `002_add_registration_requests.py` |
| 003 | Safety rules flags | `003_safety_rules_flags.py` |

> ⚠️ **Внимание:** models/__init__.py экспортирует только User, UserRoleEntry, RegistrationRequest. Остальные модели (Inspection, Checklist, Enterprise, SubDepartment и т.д.) не экспортированы, что может привести к ошибкам Alembic при автогенерации миграций.

---

## 9. Demo Access

| Поле | Значение |
|------|----------|
| Email | `admin@inspectra.ru` |
| Пароль | `password` |

> Доступно на странице логина как подсказка.

---

## 10. Справочник статусов

### InspectionStatus
| Значение | Russian | Цвет (MUI) |
|----------|---------|------------|
| `draft` | Черновик | default |
| `in_progress` | В процессе | warning |
| `completed` | Завершена | success |
| `submitted` | Отправлена | info |
| `archived` | Архив | default |

### AnswerStatus
| Значение | Russian |
|----------|---------|
| `pass` | Пройден |
| `fail` | Нарушение |
| `na` | Не применимо |

### ChecklistType
| Значение | Russian |
|----------|---------|
| `repair` | Ремонтное |
| `hot_work` | Открытый огонь |
| `work_at_height` | На высоте |
| `gas_dangerous` | Газоопасные |
| `earth_work` | Земляные работы |
| `lifting` | Грузоподъёмные |
| `electrical` | Электробезопасность |
| `workspace` | Рабочее место |

### Registration Request Status
| Значение | Описание |
|----------|----------|
| `pending` | Ожидает рассмотрения |
| `approved` | Одобрена → создан User |
| `rejected` | Отклонена (с причиной) |

---

*Файл создан на основе анализа исходного кода проекта. Все сведения подтверждены просмотром файлов. TBD отмечены как неизвестные или не подтверждённые данные.*
