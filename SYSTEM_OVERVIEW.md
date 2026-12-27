# Inspectra — системный обзор

> **Дата обновления:** 23.12.2026
> **Назначение:** актуальное описание архитектуры, API, модели данных и правил работы системы.

---

## 1. Архитектура

```
┌──────────────────────────────────────────────────────────────────────┐
│                        Docker (docker compose)                       │
├────────────┬─────────────┬───────────────┬──────────────┬────────────┤
│ frontend   │  backend    │ celery-worker │ celery-beat  │ postgres   │
│ nginx:80   │ FastAPI:8000│  Celery       │  Celery      │ 15-alpine  │
│ React SPA  │ REST /api/v1│  задачи       │  расписание  │ :5432      │
└─────┬──────┴──────┬──────┴───────┬───────┴──────────────┴─────┬──────┘
      │             │              │                            │
      │       ┌─────▼─────┐  ┌─────▼─────┐                ┌─────▼─────┐
      └──────►│  backend  │─►│   Redis   │                │  MinIO    │
              │  proxy    │  │  :6379    │                │ :9000/9001│
              └───────────┘  └───────────┘                └───────────┘
                                 ▲
                         ┌───────┴────────┐
                         │ inspectra_mobile │
                         │ Flutter (офлайн) │
                         └────────────────┘
```

**Технологический стек**

| Слой | Технологии |
|---|---|
| Backend | Python 3.11+, FastAPI, SQLAlchemy 2.0 (async), Alembic, Pydantic v2 |
| БД / очередь / файлы | PostgreSQL 15, Redis 7, MinIO (S3) |
| Фоновые задачи | Celery worker + beat (расписание Europe/Moscow) |
| Web | React 18, TypeScript, Vite 5, MUI 5, React Query v5, Zustand, react-hook-form + Zod |
| Mobile | Flutter (Dart 3.12), Provider, Dio, Drift/SQLite, go_router, camera/geolocator, local_auth, Firebase Messaging |
| Аутентификация | JWT HS256 (access 15 мин, refresh 7 дней), bcrypt, ECDSA P-256 для биометрии |
| Отчёты | python-docx, WeasyPrint (PDF), python-pptx, openpyxl |

---

## 2. Роли и доступ

| Роль | Назначение |
|---|---|
| `admin` | Полный доступ: пользователи, организации, подрядчики, чек-листы, настройки, все инспекции |
| `inspector` | Назначенные инспекции: заполнение чек-листов, ответы, фото |
| `manager` | Руководитель: инспекции и отчёты в пределах своей зоны видимости |
| `contractor` | Представитель подрядной организации: связанные инспекции и уведомления |

У пользователя может быть несколько ролей (`user_roles`). Зона видимости определяется `scope_level`:

- `admin` — все данные (только роль `admin`);
- `organization` — организация (`organization_id`);
- `enterprise` — предприятие (`enterprise_id`);
- `department` — подразделение (`enterprise_id`, `department_id`).

Для роли `contractor` дополнительно задаётся `contractor_organization_id`. Проверки доступа сосредоточены в `backend/src/api/deps.py` (`enterprise_scope_condition`, `inspection_scope_condition`, `ensure_*_access`) и `AuthService._compute_scope()`.

---

## 3. Backend (`backend/`)

### 3.1 Структура

```
backend/src/
├── main.py                  # FastAPI, CORS, GZip, единый формат ошибок, lifespan
├── config.py                # pydantic-settings (.env), валидация JWT_SECRET
├── core/
│   ├── constants.py         # UserRole, ChecklistType, InspectionStatus, AnswerStatus, NAType, ...
│   ├── dependencies.py      # get_db (AsyncSession), engine
│   ├── security.py          # bcrypt, JWT, проверка сложности пароля
│   ├── token_blacklist.py   # in-memory blacklist + периодическая очистка (300 с)
│   ├── rate_limiter.py      # login 5/5 мин, registration 3/10 мин, refresh 30/мин, biometric 10/5 мин
│   ├── scoring.py           # единая формула оценки инспекции
│   ├── biometric_crypto.py  # проверка подписи ECDSA P-256
│   ├── errors.py, health.py
│   └── constants.py
├── api/
│   ├── deps.py              # get_current_user, require_role, scope-проверки
│   └── v1/                  # роутеры с префиксом /api/v1
├── models/                  # SQLAlchemy-модели
├── schemas/                 # Pydantic v2 схемы
├── services/                # бизнес-логика
├── repositories/            # слой доступа к данным
└── workers/                 # Celery app + report_gen (расписание)
```

### 3.2 API (`/api/v1`)

| Группа | Префикс | Основные эндпоинты |
|---|---|---|
| Auth | `/auth` | `POST /login`, `POST /refresh`, `POST /logout`; биометрия: `POST /biometric/register`, `POST /biometric/challenge`, `POST /biometric/login`, `DELETE /biometric/devices/{device_id}` |
| Users | `/users` | `GET /`, `GET /me`, `PUT /me`, `POST /me/change-password`, `GET/POST/PUT/DELETE /{id}`, `POST /{id}/reset-password` |
| Checklists | `/checklists` | CRUD чек-листов, `POST /{id}/sections`, `POST /sections/{id}/items`; CRUD `/safety-rules` (глобальные правила) |
| Checklist types | `/checklist-types` | CRUD типов чек-листов |
| Inspections | `/inspections` | `GET /`, `GET /{id}`, `POST /`, `PATCH /{id}`, `POST /{id}/start`, `POST /{id}/complete`, `DELETE /{id}`, `DELETE /all`, `GET /{id}/report` (PDF/DOCX); чек-листы инспекции: `GET/POST /{id}/checklists/...`, `DELETE /checklists/{id}/answers/{item_id}` |
| Media | `/media` | `POST /upload`, `POST /presigned`, `GET /answer/{id}/photos`, `GET /{id}/content` (proxy с JWT), `DELETE /{id}` |
| Organizations | `/organizations` | CRUD организаций, `/tree`, предприятия и подразделения (`/enterprises`, `/{org}/enterprises`, `/enterprises/{id}/departments`, ...); алиас `GET /enterprises/` |
| Contractors | `/contractors` | CRUD подрядных организаций |
| Registration | `/registration` | `POST /request` (публично), `GET /requests`, `GET /requests/{id}`, `PATCH /{id}/approve`, `PATCH /{id}/reject`, `DELETE /{id}` |
| Reports | `/reports` | `GET /weekly/{week_start}`, `GET /monthly/inspector/{inspector_id}`, `GET /dashboard/summary` |
| Settings | `/settings` | `GET /all`, `GET /{key}`, `PUT /{key}`, `PATCH /bulk` |
| Mobile | `/mobile` | `GET /bootstrap`, `GET /sync?since=...` (delta-sync + tombstones) |
| Notifications | `/notifications` | `GET/PUT /settings`, `PUT /settings/{event_key}`; inbox: `GET /notifications/inbox`, `GET /unread-count`, `POST /{id}/read`, `POST /read-all`, `DELETE /{id}` |
| Push | `/push` | `GET /web/config`, `GET /status`, `POST/DELETE /web/subscribe`, `POST/DELETE /mobile/register` |
| Health | `/health` | проверка доступности приложения и БД |

Единый формат ошибок: `{"error": {"code", "message", "status", "details"}}`. Swagger — `/docs`.

### 3.3 Модель данных

Основные сущности:

- `Organization` → `Enterprise` → `SubDepartment` (дерево через `parent_id`); `ContractorOrganization`.
- `User` → `UserRoleEntry` (роль, scope, привязки к организации/предприятию/подразделению/подрядчику); `BiometricDevice`.
- `Checklist` → `ChecklistSection` → `ChecklistItem`; `ChecklistNormativeRef`, `ChecklistItemFlags`, `ChecklistItemTimeEstimate`, зависимости пунктов; `GlobalSafetyRule`; `ChecklistType`.
- `Inspection` → `InspectionChecklist` → `InspectionItemAnswer` → `InspectionPhoto`; `InspectionWorkPermit`.
- `RegistrationRequest`, `SystemSetting`, `SyncTombstone`.
- Уведомления: `NotificationSetting`, `NotificationRecipient`, `UserNotification`, `PushSubscription`.

Ключевые поля инспекции: `inspection_no` (формат `INS-YYYY-NNNN`), `status`, `primary_inspector_id` / `secondary_inspector_id`, `workplace`, `checklist_types`, `score`, `violations_count`, `source` (`web` / `mobile` / `api`), `client_uuid`.

Перечисления: `UserRole` (`admin`, `inspector`, `manager`, `contractor`), `InspectionStatus` (`draft`, `in_progress`, `completed`, `archived`), `AnswerStatus` (`pass`, `fail`, `na`), `NAType` (`not_required`, `no_data`, `cannot_check`), `ChecklistType` (8 типов), `UserScopeLevel`.

Миграции Alembic: `backend/migrations/versions/` (последняя — `035_user_notifications`).

### 3.4 Бизнес-правила

**Жизненный цикл инспекции:** `draft → in_progress → completed → archived`.

- Ответы и фото доступны только в статусе `in_progress`; вне его — режим только чтения, backend возвращает 409.
- Завершение инспекции проверяет: все пункты отвечены (или определён автоответ), у нарушений есть комментарий, обязательные фото приложены (`_validate_inspection_completion`).
- У каждого нарушения должен быть комментарий и при необходимости фото; `photo_required_yes` / `photo_required_no` задают обязательность.

**Оценка (`core/scoring.py`):**

- «Не применимо — Не требуется» и «Не применимо — Невозможно проверить» считаются как «Да».
- «Не применимо — Нет данных» считается как «Нет».
- Если в разделе чек-листа есть хотя бы один «Нет», все отвеченные пункты раздела считаются «Нет» для расчёта.
- `score = round(pass / (pass + fail) * 100)`, при отсутствии ответов — 0.
- Нарушения (отдельно от оценки): только ответы «Нет» (`status = fail`). «Не применимо — Нет данных» в оценке считается как «Нет», но нарушением не считается, в счётчик нарушений, в списки нарушений интерфейса и в отчёты не попадает.

**Зависимости пунктов:** зависимости задаются в шаблоне, валидируются на отсутствие циклов/дублей/самоссылок; при срабатывании триггера зависимый пункт получает автоматический ответ (`is_auto = true`), ручной ответ снимает автоматический.

**Офлайн-синхронизация:** `client_uuid` для инспекций/чек-листов, `client_answer_id` для ответов (идемпотентность по `(inspection_checklist_id, client_answer_id)`), конфликт при расхождении версий → `409 ANSWER_CONFLICT`, удаления передаются через `SyncTombstone`. Мобильный bootstrap отдаёт справочники, активные шаблоны и инспекции в зоне видимости; `GET /mobile/sync?since=` — только изменённое после `since`.

### 3.5 Безопасность

| Механизм | Реализация |
|---|---|
| Пароли | bcrypt (12 rounds), проверка сложности при регистрации |
| Токены | JWT HS256; access — 15 минут, refresh — 7 дней; rotation при refresh |
| Blacklist | In-memory `TokenBlacklist` по самому JWT-токену; очистка каждые 300 с; при рестарте очищается (single-instance) |
| Rate limiting | In-memory sliding window на login/registration/refresh/biometric |
| Роли и scope | `get_current_user_full`, `require_role`, scope-условия для организаций/инспекций |
| Биометрия | Одноразовый challenge, подпись ECDSA P-256 (Android Keystore), устройство хранится в `biometric_devices`; `BIOMETRIC_ENABLED` (по умолчанию `true`) |
| Секреты | `JWT_SECRET` обязателен ≥32 символов, слабые значения отклоняются при старте |
| Медиа | Фото отдаются через backend proxy с проверкой прав; публичный MinIO не используется |
| CORS | `CORS_ORIGINS` — список или строка через запятую |

### 3.6 Фоновые задачи (Celery)

| Задача | Расписание (Europe/Moscow) | Описание |
|---|---|---|
| `workers.report_gen.generate_weekly_presentation` | четверг 09:00 | Еженедельная презентация PPTX за период «четверг — среда» |
| `workers.report_gen.generate_monthly_inspector_reports` | 1-го числа 00:05 | Месячные отчёты инспекторов за предыдущий календарный месяц |

Отчёты сохраняются в MinIO, метаданные — в `system_settings`.

### 3.7 Отчётность

- Отчёт о проведённой инспекции: `GET /api/v1/inspections/{id}/report` (PDF или DOCX), доступен для статусов `completed`/`archived`; содержит реестр нарушений и фотоотчёт.
- Сводки: `GET /reports/weekly/{week_start}`, `GET /reports/monthly/inspector/{inspector_id}`, `GET /reports/dashboard/summary`.
- Настройки отчётов — в `system_settings` (`auto_generate_acts`, `weekly_pptx_reports` и др.).

### 3.8 Уведомления

События (`notification_service.EVENT_DEFINITIONS`):

- `registration_request_created` — новая заявка на регистрацию;
- `inspection_started` — инспекция переведена «В работу»;
- `inspection_completed` — инспекция завершена;
- `inspection_critical_violation` — нарушение с флагом «Остановка работ» / «Грубое нарушение».

Настройки событий и получателей (роль / пользователь / e-mail) редактируются администратором. Доставка: in-app inbox (всегда), Web Push (VAPID) и мобильный FCM HTTP v1 при наличии ключей, e-mail через SMTP (по умолчанию выключен: `NOTIFICATIONS_ENABLED=false`).

---

## 4. Frontend (`frontend-web/`)

### 4.1 Структура

```
frontend-web/src/
├── api/          # axios-клиент, модули API
├── components/   # AppLayout, RouteGuard, LoadingScreen, ...
├── hooks/        # React Query хуки
├── lib/          # queryClient и утилиты
├── pages/        # страницы
├── push/         # Web Push
├── stores/       # authStore, uiStore, toastStore (Zustand)
├── theme/        # MUI-тема
├── types/        # типы домена
└── routes.tsx    # маршруты
```

### 4.2 Маршруты

| Путь | Страница | Доступ |
|---|---|---|
| `/login`, `/register` | LoginPage, RegisterPage | публично |
| `/` | DashboardPage | авторизация |
| `/inspections`, `/inspections/new`, `/inspections/:id` | список, создание, детали | авторизация |
| `/inspections/:id/checklists/:checklistId` | заполнение чек-листа | авторизация |
| `/inspections/:id/violations/:answerId` | карточка нарушения | авторизация |
| `/checklists`, `/checklists/new`, `/checklists/:id`, `/checklists/:id/edit` | чек-листы и редактор | авторизация |
| `/organizations` | организации, предприятия, подразделения | авторизация |
| `/contractors` | подрядные организации | `admin` |
| `/users` | пользователи | `admin` |
| `/settings`, `/settings/notifications` | настройки и настройки уведомлений | `admin` |
| `/notifications` | входящие уведомления | авторизация |
| `/mobile-app` | страница мобильного приложения | авторизация |
| `/profile` | профиль | авторизация |

Особенности: обычные импорты страниц (не `React.lazy`), `RouteGuard` проверяет наличие роли, `authStore` без `persist` (синхронный localStorage + проверка TTL JWT), `api/client.ts` автоматически обновляет access-токен при 401 и повторяет запрос. Меню скрывает разделы «Организация» и «Чек-листы» для `inspector`/`contractor`.

### 4.3 Тесты

Vitest + Testing Library + jsdom: `npm test` (8 тестовых файлов: роли, authStore, пользователи, чек-листы, заполнение, завершение инспекции и др.).

---

## 5. Mobile (`inspectra_mobile/`)

**Версия:** `3.2.0+15` (Flutter, Android; iOS-часть биометрии не реализована).

Офлайн-первое приложение инспектора:

- `core/` — конфиг, сеть, auth (JWT + биометрия), DI, router, тема, уведомления;
- `data/` — модели, remote API, репозитории, локальная БД Drift (`app_database.dart`, `tables.dart`);
- `features/` — splash, auth/bootstrap, home, inspections, checklists, photos, sync, notifications, profile;
- `widgets/` — AppHeader, BrandShield, StatusChip, OfflineBanner, AppBottomNav и др.

Ключевые возможности:

- Авторизация, хранение токенов в secure storage, вход по биометрии (Android Keystore, ECDSA P-256).
- Bootstrap после входа: загрузка справочников, шаблонов и инспекций в локальную БД; работа без сервера.
- Создание инспекции, заполнение чек-листов (Да/Нет/Н/П, комментарии, зависимости, автоответы), фото со штампом и геометкой.
- Локальная очередь синхронизации с повторами, backoff, обработкой конфликтов; delta-sync и tombstones.
- Автоопределение сервера: список разрешённых адресов, прозвон, сканирование подсети /24, индикатор доступности.
- FCM push-уведомления и экран уведомлений.
- Маршруты: `/splash`, `/bootstrap`, `/login`, `/home`, `/inspections`, `/inspections/new`, `/inspections/:id`, `/checklists/:inspectionId/:checklistId`, `/notifications`, `/profile`.

Сборка и проверки:

```bash
flutter pub get
dart run build_runner build
flutter analyze --no-pub
flutter test
flutter build apk --debug
```

В `allowedServerUrls` первым указан production-адрес `https://inspectra.tech/api/v1`; резервный адрес — `http://10.0.2.2:8000/api/v1` (хост Android-эмулятора). Для физического устройства по USB: `adb reverse tcp:8000 tcp:8000`. Для сканирования подсети используется порт 8000 и `/health`.

---

## 6. Инфраструктура и конфигурация

### 6.1 Docker Compose

| Сервис | Образ/сборка | Порты | Назначение |
|---|---|---|---|
| `postgres` | postgres:15-alpine | 5432 | БД |
| `redis` | redis:7-alpine | 6379 | брокер Celery, кэш |
| `minio` | alpine/minio | 9000/9001 | S3-хранилище фото |
| `backend` | `backend/Dockerfile` | 8000 | FastAPI; при старте применяет `alembic upgrade head` |
| `celery-worker` | `backend/Dockerfile` | — | фоновые задачи |
| `celery-beat` | `backend/Dockerfile` | — | расписание |
| `frontend` | `frontend-web/Dockerfile` | 80 | nginx + собранный SPA + APK |

### 6.2 Переменные окружения

Корневой `.env` (см. `.env.example`): `POSTGRES_*`, `MINIO_*`, `JWT_SECRET`, `CORS_ORIGINS`, `PUSH_NOTIFICATIONS_ENABLED`, `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `VAPID_SUBJECT`, `FCM_PROJECT_ID`, `FCM_SERVICE_ACCOUNT_FILE`, `FCM_SERVICE_ACCOUNT_JSON`.

`backend/.env` (см. `backend/.env.example`): `DATABASE_URL`, `REDIS_URL`, `MINIO_ENDPOINT`, `MINIO_PUBLIC_ENDPOINT`, `MINIO_BUCKET`, `MINIO_ACCESS_KEY`, `MINIO_SECRET_KEY`, `MINIO_SECURE`, `JWT_ALGORITHM`, `JWT_ACCESS_TOKEN_MINUTES`, `JWT_REFRESH_TOKEN_DAYS`, `BIOMETRIC_ENABLED`, `MAX_PHOTO_SIZE_MB`, `MAX_PHOTOS_PER_ANSWER`, `NOTIFICATIONS_ENABLED`, `SMTP_*`, `CORS_ORIGINS`, `debug`.

---

## 7. Тесты и проверки

| Часть | Команда | Примечание |
|---|---|---|
| Backend | `cd backend && pytest` | отдельная БД `inspectra_test`; ~245 тестовых функций в 21 файле |
| Web | `cd frontend-web && npm test` | Vitest, 8 тестовых файлов |
| Web build | `npm run build` | TypeScript + Vite |
| Mobile | `cd inspectra_mobile && flutter test` | 14 тестовых файлов |
| Mobile analyze | `flutter analyze --no-pub` | без параметра `--no-pub` команда зависает |

---

## 8. Известные ограничения

- Blacklist токенов и rate limiter — in-memory: рассчитаны на single-instance backend и очищаются при рестарте.
- E-mail-уведомления по умолчанию выключены до настройки SMTP; Web Push/FCM требуют ключей.
- Биометрия в iOS не поддержана (`isAvailable() = false`).
- Логотип из `brand/` не интегрирован в веб- и мобильное приложение.
- В production-деплое (VDS) HTTPS/firewall/бэкапы настраиваются по `DEPLOY.md`.
