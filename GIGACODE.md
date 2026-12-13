# Inspectra — GigaCode Context

## Project
B2B SaaS для инспекций промышленной безопасности. 4 роли: Admin, Scheduler, Coordinator, Inspector.
3 кода: FastAPI бэкенд, React фронтенд, Flutter мобильное приложение.

> ⚠️ **ОБЯЗАТЕЛЬНО: После каждого изменения кода — пересобирай контейнеры, запускай их и проверяй, что изменения применились в контейнере!**
> Это неотъемлемая часть завершения любой задачи — проект запускается в Docker.
> ```bash
> docker compose up -d --build backend    # после изменений в backend/
> docker compose up -d --build frontend   # после изменений в frontend-web/
> docker compose up -d --build            # после изменений в обоих
> ```
> Без пересборки контейнеры не увидят изменения.
> **После пересборки и запуска обязательно убедись, что изменения реально применились в контейнере:**
> ```bash
> docker compose ps                                             # контейнеры запущены и healthy
> docker compose exec backend grep -n "<маркер изменения>" /app/<путь_к_файлу>   # изменения внутри образа
> docker compose logs --tail=50 backend                         # старт без ошибок
> docker compose logs --tail=50 frontend
> ```

## Docker (docker-compose.yml) — 7 сервисов
```
docker compose up -d          # запустить всё
docker compose up -d postgres redis minio  # только инфраструктура
docker compose logs -f backend    # логи
docker compose exec backend bash  # shell в контейнере
docker compose down -v            # полная очистка
```

Сервисы: postgres:15, redis:7, minio (S3), backend (FastAPI:8000), celery-worker, celery-beat, frontend (nginx:80).
Dev-оверрайд: `docker-compose.override.yml` — монтирует исходники для hot-reload.

## Backend (backend/)
```
python -m uvicorn src.main:app --reload   # dev-сервер (port 8000)
alembic upgrade head                       # миграции
```

Структура: `src/{main,config,core,api/v1,models,schemas,services,workers}`
- `src/main.py` — FastAPI app, middleware, error handlers, startup periodic_cleanup
- `src/config.py` — pydantic-settings, `.env` через `model_config.env_file`
- `src/api/deps.py` — `get_current_user` (JWT decode + blacklist check), `require_role`, `require_any_role`
- `src/api/v1/router.py` — prefix `/api/v1`, 9 тегов: auth, users, checklists, inspections, media, platforms, reports, registration, settings
- `src/core/token_blacklist.py` — in-memory blacklist, cleanup каждые 300с
- `src/core/dependencies.py` — `get_db` (AsyncSession), engine
- `src/models/base.py` — Base, TimestampMixin, UUIDMixin, `pg_enum()` helper
- `src/services/` — business logic: auth, checklist, export, inspection, media, rbac
- `src/workers/` — Celery: app, notification, photo_sync, report_gen
- `src/schemas/` — Pydantic v2 schemas (base + domain)

## Frontend (frontend-web/)
```
npm run dev          # Vite, port 3000, proxy /api → localhost:8000
npm run build        # production сборка
```

Структура: `src/{api,App.tsx,components,hooks,lib,main.tsx,mock,pages,routes.tsx,stores,theme,types}`
- `src/routes.tsx` — **обычные import** (НЕ React.lazy). RouteGuard для auth/role. 11 маршрутов + login/register.
- `src/api/client.ts` — axios instance с **refresh token retry** (401 → auto refresh → retry).
- `src/stores/authStore.ts` — Zustand, **без persist middleware**. Синхронное localStorage: load при init, save на каждое изменение. **Проверка TTL токена при загрузке** — если access token истёк, сессия сбрасывается.
- `src/stores/toastStore.ts` — toast notifications.
- `src/theme/` — MUI theme.
- `@/` alias → `./src/`.
- **Важно:** `PlansPage.tsx` использует `useEffect` для загрузки данных (не `useState`).

## Mobile (inspectra_mobile/)
Flutter 3.44+, Dart 3.12.2. Стек: Provider (state), Dio (HTTP), Drift/SQLite
(локальная БД), go_router (навигация), camera/image_picker/geolocator/image
(фото со штампом даты/времени/геометки), connectivity_plus (офлайн-индикатор).

Офлайн-первое приложение инспектора: авторизация, создание инспекции
(каскад Организация → Предприятие → Подразделение с фильтрацией по scope),
заполнение чек-листов, фото со штампом, очередь синхронизации.

```
flutter pub get
dart run build_runner build        # генерация Drift (app_database.g.dart)
flutter run                        # запуск (API_BASE_URL по умолчанию 10.0.2.2:8000)
flutter build apk --debug          # сборка APK (compileSdk = 37)
```

Структура `lib/`: `core/` (config, network, auth, di, router, theme, constants),
`data/` (models, remote, repositories, local/Drift), `features/` (auth,
inspections, checklists, photos, sync, profile, splash).

> Конфигурация API задаётся `--dart-define=API_BASE_URL=http://host:8000/api/v1`.
> По умолчанию `http://10.0.2.2:8000/api/v1` (хост из Android-эмулятора).
> Адрес сервера можно сменить в приложении: **Профиль → «Адрес сервера»**
> (сохраняется в secure storage, применяется к `Dio.options.baseUrl` в рантайме).
> Для физического устройства по USB: `adb reverse tcp:8000 tcp:8000`.

Правила редактирования: ответы/фото доступны только когда инспекция «В работе»
(`in_progress`). Для `draft`/`completed` экран заполнения переходит в режим
только чтения (баннер, неактивные кнопки); бэкенд также отклоняет сохранение
ответов (HTTP 409).

Фото (офлайн-первый режим): снятый файл сразу пишется в `LocalPhotos` и, если
ответ уже синхронизирован, загружается на сервер; иначе — уходит при
синхронизации (`SyncService`, по сети/таймеру). Локальные и серверные фото не
дублируются в UI.

## Auth Pattern
- JWT HS256: access token 15 мин, refresh 7 дней.
- Refresh token rotation: старый токен блокируется при рефреше.
- **Blacklist работает по самому JWT-токену** (не по refresh_id).
- Logout → POST /auth/logout + blacklist текущего refresh-токена.
- Все бизнес-эндпоинты защищены через `get_current_user` (HTTPBearer).
- JWT_SECRET в `.env` (не в git).

## Known Patterns & Pitfalls
- **UsersPage** — использовать `editingUserIdRef` для отслеживания редактирования, `key={openDialog}` на Dialog, явные `id` на TextField, `setSearch('')` при открытии диалога.
- **authStore** — без `persist` middleware. Синхронное чтение/запись localStorage. **Проверка TTL токена** при загрузке из localStorage.
- **CORS_ORIGINS** — принимает строку или список (field_validator).
- **Backend commit** — авто-commit в `get_db` обернут в try/except для совместимости с явными commit в endpoint'ах.
- **user_roles** — обновляются отдельно при смене роли.
- **Scope logic** — вынесена в `AuthService._compute_scope()`. Не дублируй.
- **Media upload** — использовать `asyncio.to_thread()` вместо `run_in_executor`.
- **Reports** — использовать batch-load через `id.in_(...)` вместо N+1 `db.get()`.
- **Checklist creation** — один `flush()` в конце, не в цикле.
- **List endpoints** — оборачивай `result.scalars().all()` в `list()`.

## Routes (frontend)
| Path | Component | Auth |
|------|-----------|------|
| `/login` | LoginPage | Public |
| `/register` | RegisterPage | Public |
| `/` | DashboardPage | Required |
| `/inspections` | InspectionsPage | Required |
| `/inspections/:id` | InspectionDetailPage | Required |
| `/checklists` | ChecklistsPage (tabs: checklists + safety-rules) | Required |
| `/checklists/new` | ChecklistEditorPage | Required |
| `/checklists/:id/edit` | ChecklistEditorPage | Required |
| `/checklists/:id` | ChecklistEditorPage | Required |
| `/organizations` | OrganizationsPage | Required |
| `/users` | UsersPage | Admin |
| `/settings` | SettingsPage | Admin |
| `/plans` | PlansPage | Required |
| `/assignments` | AssignmentsPage | Required |
| `/mobile-app` | MobileAppPage | Required |
| `/profile` | ProfilePage | Required |
| `*` | Navigate → `/` | — |

> ⚠️ `/safety-rules` удалён. Теперь это вкладка "Ключевые правила" в `/checklists`.

## Env & Secrets
- `backend/.env` — dev окружение (не коммитить).
- `backend/.env.example` — шаблон.
- `DEPLOY.md` — план деплоя на Ubuntu VDS.
- Production: `JWT_SECRET`, `POSTGRES_PASSWORD`, `MINIO_PASSWORD` — генерировать через `openssl rand -hex 32`.
