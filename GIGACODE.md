# Inspectra — контекст для разработчика / ИИ-ассистента

**Обновлено:** 23.12.2026

## Проект

B2B-система инспекций промышленной безопасности. Три кодовые базы: FastAPI backend, React web, Flutter mobile.
Роли: `admin`, `inspector`, `manager`, `contractor` (миграция `031_role_model_manager_contractor`). У пользователя может быть несколько ролей и scope (`admin` / `organization` / `enterprise` / `department`).

> ⚠️ **ОБЯЗАТЕЛЬНО: после каждого изменения кода — пересобирай контейнеры, запускай их и проверяй, что изменения применились в контейнере.**
> ```bash
> docker compose up -d --build backend celery-worker celery-beat   # после backend/
> docker compose up -d --build frontend                            # после frontend-web/
> docker compose up -d --build                                     # после обоих
> ```
> ```bash
> docker compose ps
> docker compose exec backend grep -n "<маркер изменения>" /app/<путь>
> docker compose logs --tail=50 backend
> curl http://localhost:8000/health
> ```
> Dev-оверрайд (`docker-compose.override.yml`) монтирует `backend/src`, `backend/migrations`, `frontend-web/src`; миграции при старте API применяет `docker-entrypoint.sh` (`alembic upgrade head`).

## Docker (7 сервисов)

```
docker compose up -d                         # запустить всё
docker compose up -d postgres redis minio    # только инфраструктура
docker compose logs -f backend
docker compose exec backend bash
docker compose down -v                       # остановить и удалить тома
```

Сервисы: `postgres:15-alpine` (5432), `redis:7-alpine` (6379), `minio` (9000/9001), `backend` (FastAPI:8000), `celery-worker`, `celery-beat`, `frontend` (nginx:80).

## Backend (`backend/`)

```
cd backend
python -m uvicorn src.main:app --reload    # dev-сервер (8000)
alembic upgrade head                        # миграции
pytest                                      # тесты (отдельная БД inspectra_test)
```

Структура `src/`: `main.py`, `config.py`, `api/v1`, `core`, `models`, `schemas`, `services`, `repositories`, `workers`.

Роутеры `/api/v1` (теги): `auth`, `users`, `checklists`, `checklist-types`, `inspections`, `media`, `reports`, `registration`, `settings`, `organizations`, `mobile`, `contractors`, `notifications`, `push`; плюс глобальный алиас `GET /enterprises/` и `/health`.

Ключевые модули:
- `src/config.py` — pydantic-settings, `.env`; `JWT_SECRET` обязателен и проверяется на слабость/длину.
- `src/api/deps.py` — `get_current_user`, `get_current_user_full`, `require_role`, scope-условия (`enterprise_scope_condition`, `inspection_scope_condition`, `ensure_*_access`).
- `src/core/token_blacklist.py` — in-memory blacklist по самому JWT; очистка каждые 300 с.
- `src/core/rate_limiter.py` — login 5/5 мин, registration 3/10 мин, refresh 30/мин, biometric 10/5 мин.
- `src/core/scoring.py` — единая формула оценки (правила «Н/П» и раздела).
- `src/services/` — `auth_service` (в т.ч. `_compute_scope`), `checklist_service`, `checklist_dependencies`, `inspection_service`, `inspection_report_service` (PDF/DOCX), `export_service`, `media_service`, `notification_service`, `push_service`, `rbac_service`, `tombstone_service`, `user_service`.
- `src/workers/` — Celery app + `report_gen` (еженедельная презентация чт 09:00, месячные отчёты 1-го числа 00:05, Europe/Moscow). Расписание в `src/workers/app.py`.
- Миграции: `backend/migrations/versions/` (последняя `035_user_notifications`).

Бизнес-правила, которые нельзя ломать:
- Ответы/фото доступны только в статусе инспекции `in_progress`; иначе 409.
- Завершение инспекции требует всех ответов, комментариев у нарушений и обязательных фото.
- Нарушение — только ответ «Нет» (`status = fail`). «Не применимо — Нет данных» учитывается в расчёте оценки как «Нет» (`core/scoring.py::effective_outcome`), но не является нарушением (`is_violation`): не входит в `violations_count`, списки нарушений (веб/мобильный), отчёты и акты.
- Ответ «Не применимо» выбирается из меню, раскрывающегося из самой кнопки (веб — `Menu`, мобильный — `showMenu` в `AnswerTile`), выбранная причина отображается на кнопке.
- Зависимости пунктов: валидация без циклов/дублей; автоответы с `is_auto=true`.
- Офлайн-синхронизация: `client_uuid`, `client_answer_id`, `SyncTombstone`, 409 `ANSWER_CONFLICT`.

## Frontend (`frontend-web/`)

```
npm run dev       # Vite, прокси /api → localhost:8000
npm run build
npm test          # Vitest + Testing Library
```

Структура `src/`: `api`, `components`, `hooks`, `lib`, `pages`, `push`, `stores`, `theme`, `types`, `routes.tsx`.
- `routes.tsx` — обычные import (НЕ `React.lazy`), `RouteGuard` для auth/role. Актуальные маршруты: `/`, `/inspections`, `/inspections/new`, `/inspections/:id`, `/inspections/:id/checklists/:checklistId`, `/inspections/:id/violations/:answerId`, `/checklists`, `/checklists/new`, `/checklists/:id`, `/checklists/:id/edit`, `/organizations`, `/contractors` (admin), `/users` (admin), `/settings` (admin), `/settings/notifications` (admin), `/notifications`, `/mobile-app`, `/profile`.
- `src/api/client.ts` — axios с refresh-token retry (401 → refresh → retry).
- `src/stores/authStore.ts` — Zustand без `persist`; синхронный localStorage + проверка TTL JWT при загрузке.
- `src/components/AppLayout.tsx` — меню; инспектору/подрядчику скрыты «Организация» и «Чек-листы».
- `apex`-подобных библиотек нет; UI — MUI 5.

## Mobile (`inspectra_mobile/`)

Flutter (Dart 3.12.2), версия `3.3.0+16`. Стек: Provider, Dio, Drift/SQLite, go_router, camera/geolocator/image, connectivity_plus, local_auth, firebase_messaging.

```
flutter pub get
dart run build_runner build          # Drift (app_database.g.dart)
flutter analyze --no-pub             # без --no-pub зависает!
flutter test
flutter build apk --debug
```

Структура `lib/`: `core/` (config, network, auth, di, router, theme, notifications), `data/` (models, remote, repositories, local/Drift), `features/` (splash, auth, home, inspections, checklists, photos, sync, notifications, profile), `widgets/`.

- Офлайн-первый режим: bootstrap после входа, локальная БД, очередь синхронизации, delta-sync/tombstones.
- Адрес сервера: `allowedServerUrls` — первым production `https://inspectra.tech/api/v1`, резервный `http://10.0.2.2:8000/api/v1`; прозвон, сканирование подсети /24, индикатор доступности. Для устройства по USB: `adb reverse tcp:8000 tcp:8000`.
- Биометрия: Android Keystore + ECDSA P-256; iOS не поддержан.
- Правила заполнения: ответы/фото только в `in_progress`; для `draft`/`completed` — чтение; бэкенд отклоняет 409.
- Фото: сразу в `LocalPhotos`, загрузка через очередь; дубли локальных/серверных не показываются.

## Auth

- JWT HS256: access 15 мин, refresh 7 дней; rotation — старый токен в blacklist.
- Blacklist работает по самому JWT-токену (не по refresh_id).
- Logout: `POST /auth/logout` + blacklist токена.
- Все бизнес-эндпоинты защищены через `get_current_user` / `get_current_user_full`.
- Биометрия: `POST /auth/biometric/register|challenge|login`, `DELETE /auth/biometric/devices/{id}`; флаг `BIOMETRIC_ENABLED`.
- Админ для локального входа: `admin@inspectra.ru` / `admin123` (сменить в production).

## Известные паттерны и подводные камни

- **UsersPage** — `editingUserIdRef`, `key={openDialog}` на Dialog, явные `id` на TextField, `setSearch('')` при открытии диалога.
- **authStore** — без `persist`; синхронный localStorage; проверка TTL.
- **CORS_ORIGINS** — строка или список (`field_validator`).
- **Backend commit** — авто-commit в `get_db` обёрнут в try/except для совместимости с явными commit.
- **user_roles** — несколько ролей, обновляются отдельно; scope считается в `AuthService._compute_scope()`.
- **Media upload** — `asyncio.to_thread()` вместо `run_in_executor`.
- **Reports** — batch-load через `id.in_(...)`, без N+1.
- **Checklist creation** — один `flush()` в конце, не в цикле.
- **List endpoints** — `list(result.scalars().all())`.
- **Mobile state** — экраны читают локальную БД; сеть только в bootstrap и синхронизации.

## Окружение и секреты

- Корневой `.env` — для docker compose (шаблон `.env.example`).
- `backend/.env` — dev-окружение backend (шаблон `backend/.env.example`).
- Production: `JWT_SECRET`, `POSTGRES_PASSWORD`, `MINIO_SECRET_KEY` — генерировать `openssl rand -hex 32` / `secrets.token_urlsafe(48)`; не коммитить.
- `DEPLOY.md` — план развёртывания на Ubuntu VDS.
