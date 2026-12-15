# Inspectra — подробный план устранения ошибок

> Версия плана: 1.3 (статус обновлён 2026-12-15, продолжение работ)  
> Базовая точка: ветка `fix/remediation-p0`, HEAD `ad50e7e` + незакоммиченные изменения продолжения (см. ниже)  
> Назначение: самодостаточная инструкция для нового чата/разработчика, который продолжит работу без доступа к предыдущему обсуждению.

---

## Статус на 2026-12-15 (вечер) — Phase 2.5 биометрия (незакоммичено)

- **Биометрия (AUTH-03 / Phase 2.5):** in-memory `BiometricStore` удалён. Устройства хранятся в таблице `biometric_devices` (миграция `020_biometric_devices`): `device_id`, `user_id`, `device_type`, публичный ключ ECDSA P-256 (DER SPKI base64), `is_active`, `challenge` + `challenge_expires_at` (TTL 60 с), `last_login_at`.
- **Backend:** `POST /auth/biometric/register` (авторизован, принимает публичный ключ, валидирует P-256, 409 для чужого устройства); `POST /auth/biometric/challenge` — публичный, одноразовый challenge вида `inspectra-biometric-v1:{device_id}:{nonce}`, rate limit `biometric_limiter`; `POST /auth/biometric/login` — проверка подписи ECDSA(SHA-256), challenge одноразовый (повтор → 401), истечение/несовпадение → 401, 429 с `Retry-After`; `DELETE /auth/biometric/devices/{device_id}` — отзыв устройства владельцем. Смена/сброс пароля удаляет биометрические устройства пользователя. `BIOMETRIC_ENABLED=True` по умолчанию (можно выключить флагом). Проверки: `backend/tests/test_biometric.py` (7 тестов) + обновлён тест отключения флага, всего **192** backend-теста.
- **Mobile (Android):** `MainActivity.kt` — MethodChannel `com.inspectra.inspectra_mobile/biometric`: генерация ECDSA P-256 ключа в Android Keystore (`setUserAuthenticationRequired(true)`, `secp256r1`), экспорт публичного ключа, подпись `SHA256withECDSA`, удаление ключа. `BiometricService` (Dart) запрашивает `local_auth.authenticate(biometricOnly: true)` и подписывает challenge. `AuthRepository`/`AuthProvider`: включение/отключение биометрии в профиле, вход по биометрии на экране логина (сохраняется `device_id` в secure storage). AndroidManifest: `USE_BIOMETRIC`. iOS пока не поддержан (`isAvailable() = false`), функция недоступна. Проверки: `flutter analyze` — 0 issues, **32** Flutter-теста (`biometric_auth_test.dart`), `flutter build apk --debug` проходит.
- Живой стек: применена миграция `020_biometric_devices` (бэкап `backups/pre_020.dump`), `backend` healthy, challenge для незарегистрированного устройства возвращает 404 «Устройство не зарегистрировано».
- **UI-фикс:** после завершения инспекции список обновляется — `InspectionDetailPage` инвалидирует React Query `['inspections']` и `['dashboard']` перед переходом, `useInspections` делает `refetchOnMount: 'always'` и `refetchOnWindowFocus: true`. Тест `src/test/InspectionCompletion.test.tsx`; web-тестов **15**.

---

## Статус на 2026-12-15 — Phase 7, 9.5, 9.7 (незакоммичено)

| Область | Что сделано | Проверка |
|---|---|---|
| Phase 7 / OFF-01 | `ChecklistFillerScreen`: сначала кэш вопросов, затем фоновая догрузка; баннер «Данные из кэша · обновлено …»; при отсутствии кэша и сети — понятная ошибка с «Повторить»; локальные dirty-ответы накладываются на серверные | `flutter analyze` — 0 issues; тесты web/Flutter |
| Phase 7 / OFF-03 | Drift `schemaVersion: 1 → 2`: `userId` в `CachedInspections/CachedChecklists/CachedQuestions/LocalAnswers/LocalPhotos/SyncQueue`, `serverUpdatedAt` в `LocalAnswers`; `switchUser`/`clearUserData`/`clearCurrentUser`; `AuthRepository` переключает и очищает данные при login/restore/logout | 8 тестов `offline_sync_test.dart`, включая миграцию 1→2 |
| Phase 7 / OFF-02 | `SyncQueue` — основная очередь ответов и фото: `upsert`/`delete`/`upload`, идемпотентный `client_answer_id` (= `LocalAnswer.localId`), `base_updated_at`, backoff (`syncBackoff`, до 30 мин), `retry_count`, статус `failed` после 5 попыток + ручной retry, `conflict` при 409, `failedAnswers`/`conflictAnswers` в `SyncResult`; отправляются только изменённые ответы; `_update` пишет локально через последовательную цепочку `await` | 6 тестов `sync_service_test.dart` |
| Phase 7 / OFF-04 | Отмена ответа удаляет локальную запись и ставит `delete` в очередь (или вызывает `DELETE /inspections/checklists/{ic}/answers/{item_id}` при синхронизации); фото ответа чистятся | тест удаления в `sync_service_test.dart` |
| Phase 7 / конфликты | Backend: `client_answer_id` + unique `(inspection_checklist_id, client_answer_id)` (миграция `019_answer_client_id`), `client_updated_at`, `base_updated_at`, `force`; 409 `ANSWER_CONFLICT` с серверным состоянием; идемпотентный replay; `_answer_to_dict` отдаёт `updated_at`/`client_answer_id`. Mobile: диалог «Принять серверное / Оставить локальное» + баннер конфликтов | backend-тест `test_answer_idempotent_replay_and_conflict_resolution` |
| Phase 7 / фото | Лимиты 10 МБ и 10 фото на ответ в `PhotoSection`; загрузка через очередь с повтором; локальные фото видны офлайн; файл удаляется после подтверждения сервером | `flutter test` |
| Phase 9.5 | Web: `allChecklistsComplete` проверяет все пункты (backend отдаёт `answered_count`/`total_items` в `GET /inspections/{id}`); показывается число неотвеченных; завершение заблокировано до заполнения; 409 обрабатывается с обновлением данных; ответы недоступны вне `in_progress`; `console.log` убран | `npx tsc --noEmit`, `npm test` |
| Phase 9.7 | Vitest + Testing Library + jsdom: `authStore` (вход/выход/refresh), `/users/me` API, видимость админ-разделов по ролям, `ChecklistFiller` (загрузка/сохранение/409/draft), `ChecklistEditorPage` (`type_code`, `is_active`) | `cd frontend-web; npm test` — 11 passed |

Прогон: **183 backend-теста**, `flutter analyze` — 0 issues, **24 Flutter-теста**, **11 web-тестов (Vitest)**, `npx tsc --noEmit` и `npm run build` проходят. Рабочие правки пользователя в `answer_tile.dart` и `checklist_filler_screen.dart` сохранены (логика контроллеров комментариев).

---

## СТАТУС НА 2026-12-14 — читать первым (история)

### Ветка и коммиты

Ветка `fix/remediation-p0` создана от `master` (`951cbc7`) и запушена. PR открыть здесь:
https://github.com/ayarcev76/inspectra/pull/new/fix/remediation-p0

| Коммит | Что сделано |
|---|---|
| `5531ff9` | исходные незакоммиченные правки пользователя: адрес сервера на логине mobile, сохранение ответов/фото, проверка доступа к фото ответа |
| `8fe66fb` | секреты вынесены из `docker-compose.yml` в локальный `.env`, fail-fast для `JWT_SECRET`, чистка `PROGRESS.md`, `login.json` убран из индекса |
| `ed3db37` | Phase 1: RBAC (deps-хелперы, инспекции, чек-листы/типы, организации, отчёты, медиа), отдельная тестовая БД, матрица доступа |
| `7038f3d` | Phase 2 + web: отзыв сессий (`pv`-claim, blacklist refresh, logout access), политика паролей, лимиты, флаг биометрии; дашборд на `/reports/dashboard/summary`; свои организации для не-админов |
| `2375abb` | Phase 3+4: единый формат ошибок, `normalizeApiError`, удаление мёртвого сериализатора, миграция `014_schema_reconciliation`, entrypoint с `alembic upgrade head`, `/health` с проверкой БД, `alembic.ini` без пароля |
| `0fc3bdc` | baseline-миграция `000_full_schema`, ревизии `001–013` стали no-op; установка с нуля работает |
| `4734611` | удаление организации (409 с причиной вместо 500), рабочий диалог создания предприятия/подразделения, `SubDepartmentCreate.enterprise_id` необязателен |
| `2acb063` | Phase 5: неизменяемые версии чек-листов, `ic.checklist_id`, запрет удаления используемой версии, миграция `015` (бэкфилл) |
| `3232eaa` | Phase 6: правила ответов (`fail`→комментарий, `na`→подтип), правила завершения (полнота, фото по флагам), единый `score` через `src/core/scoring.py` |
| `ad50e7e` | единая функция `calculateScore` на web (`src/utils/score.ts`) и mobile (`lib/core/scoring.dart`), 6 Flutter-тестов |

### Продолжение 2026-12-14 (незакоммичено)

| Область | Что сделано | Проверка |
|---|---|---|
| Phase 8 / WRK-01 | `src/workers/__init__.py` импортирует `notification` и `report_gen`; задачи регистрируются в worker и beat; `photo_sync`-заглушка удалена | в worker и в `app.tasks` 6 прикладных задач |
| Phase 8 / WRK-02 | `report_gen.py` переписан: `async_sessionmaker` + `selectinload`, `engine.dispose()`, awareness Europe/Moscow → naive UTC, `calculate_score`, MinIO `reports/...`, метаданные в `system_settings` (`report_latest_weekly`, `report_latest_monthly`), retry | задачи вручную запущены в контейнере, объекты и записи созданы |
| Phase 8 / уведомления | SMTP/FCM реализованы, но канал выключен `NOTIFICATIONS_ENABLED=false`; задачи возвращают `{"status":"disabled"}`, а не фальшивый `sent`; `device_token` обязателен для push | unit-тесты |
| Phase 8 / расписание | weekly = четверг–среда (MSK), beat `day_of_week=4` 09:00; monthly — 1-го числа 00:05 | тесты периодов |
| Phase 8 / health | worker получил `celery inspect ping`, beat — `healthcheck: disable` (наследованный HTTP-healthcheck делал их unhealthy) | `docker compose ps` → healthy / без health |
| Phase 10 / MEDIA-01 | только JPEG/PNG/WebP по магическим байтам, лимит 10 МБ и 10 фото на ответ, `nosniff` + CSP sandbox, object key вместо публичного URL, `checksum` + unique `(answer_id, checksum)` и идемпотентная загрузка, удаление orphan-объектов, presigned только для разрешённых MIME | 8 unit-тестов, миграция `016` |
| Phase 9 / FE-01 | `npx tsc --noEmit` → 0 ошибок, `npm run build` проходит | команды в разделе проверки |
| Phase 9 / FE-02 | сессия не сбрасывается при истёкшем access, если refresh ещё есть | ручной сценарий |
| Phase 9 / FE-03 | профиль отправляет только `full_name`, `email`, `manager_email`, подгружает `/users/me` | — |
| Phase 9 / FE-04 | редактор отправляет `type_code` и `is_active` при обновлении (создаёт новую версию) | — |
| Phase 2.4 | `POST /users/{id}/reset-password` (admin) генерирует временный пароль и отзывает сессии; `password_salt` удалён (`018`); хеш пароля очищается в заявке после approve/reject | 2 интеграционных теста |
| Phase 6.4 | `DELETE /inspections/checklists/{ic}/answers/{item_id}` удаляет ответ, фото и пересчитывает score (только `in_progress`) | интеграционный тест |
| Phase 6.6 | выдача `inspection_no` сериализована `pg_advisory_xact_lock(1, year)` | smoke/тесты создания |
| DB-01 (доп.) | миграция `017`: `system_settings.setting_type` ENUM → VARCHAR(32), как в модели. Без неё INSERT из воркера падал `DatatypeMismatchError` | живой запуск задач |

Тестовый прогон после продолжения: **181 backend-тест зелёный**, `flutter analyze` — 0 issues, `flutter test` — 9 passed, `docker compose ps` — backend/frontend/minio/postgres/redis/worker healthy.

### Что уже закрыто по реестру дефектов

- **SEC-01 / SEC-02** — секреты в compose и `.env.example` убраны, JWT/PostgreSQL/MinIO ротированы, remote без токена. **Проверить вручную:** старый GitHub PAT должен быть отозван в аккаунте GitHub (из чата это не проверить).
- **AUTH-01** — `typ`, `jti`, `iat`, `pv`; refresh проверяет blacklist и `pv`, блокируется до своего `exp`; logout отзывает refresh и текущий access; смена пароля инвалидирует все токены. **Не сделано:** единая сессия/«выйти со всех устройств» как отдельная функция, self-service reset пароля.
- **AUTH-02** — `/users/me` и `/users/me/change-password` объявлены до `/{user_id}`, `user_id` типизирован `UUID`; есть регрессионный тест маршрутов.
- **AUTH-03** — биометрия реализована через подпись одноразового challenge ключом устройства (ECDSA P-256 в Android Keystore); устройства и публичные ключи в БД (`020_biometric_devices`), challenge одноразовый с TTL 60 с, rate limit, отзыв устройства, сброс при смене пароля. `BIOMETRIC_ENABLED=true` по умолчанию (можно выключить). iOS-подпись пока не реализована — кнопка не показывается.
- **RBAC-01 / RBAC-02 / RBAC-03** — доступ к инспекциям, ответам, чек-листам, типам, организациям, предприятиям, отчётам и медиа проверяется по ролям из БД; 15+ тестов матрицы. `scope_level=admin` без роли `admin` прав не даёт.
- **DB-01** — схема согласована: `014` добавила FK (`checklists.type_code`, `checklists.organization_id`, `inspection_checklists.checklist_type_code`), UNIQUE `user_roles`, NOT NULL для timestamps; удалены легаси-колонки `inspections.number/location` и тип `user_scope_level`.
- **DB-02** — `docker-entrypoint.sh` ждёт PostgreSQL, выполняет `alembic upgrade head` (только для процесса API), логирует ревизию; `alembic.ini` без пароля; entrypoint и Dockerfile используют один сервер — uvicorn в один процесс (in-memory rate limiter/blacklist несовместимы с несколькими воркерами).
- **DATA-01** — правка шаблона создаёт новую версию, инспекции привязаны к `checklist_id`, старую используемую версию удалить нельзя (409).
- **BIZ-01 / BIZ-02** — правила ответов и завершения на сервере, единая формула `score = pass / (pass + fail) * 100` на backend, web и mobile.
- **WRK-01 / WRK-02** — все прикладные задачи зарегистрированы (6 задач); `report_gen` на `async_sessionmaker` + `selectinload`, отчёты в MinIO и `system_settings`; `photo_sync`-заглушка удалена; уведомления выключены флагом до настройки SMTP/FCM.
- **MEDIA-01** — только JPEG/PNG/WebP по магическим байтам, лимиты 10 МБ и 10 фото на ответ, `nosniff`/CSP, object key вместо публичного URL, идемпотентность по `checksum`, удаление orphan-объектов; миграция `016`.
- **FE-01…FE-04** — `npx tsc --noEmit` — 0 ошибок, `npm run build` проходит; сессия сохраняется при валидном refresh; профиль отправляет только поля backend; редактор чек-листа отправляет `type_code` и `is_active`.
- **Остатки Phase 2/6** — админский сброс пароля (`POST /users/{id}/reset-password`) с отзывом сессий, удаление ответа (`DELETE /inspections/checklists/{ic}/answers/{item_id}`) с пересчётом score, сериализация `inspection_no` через advisory-lock; `password_salt` удалён (`018`).
- **TEST-01 (частично)** — тестовая БД `inspectra_test`, `NullPool`, изоляция фикстур, **181** backend-тест зелёный; тесты больше не пишут в рабочую БД. `frontend-web` Vitest ещё не настроен.

### Ключевые изменения архитектуры, о которых нужно знать

1. **Миграции перестроены:** `000_full_schema` создаёт всю схему из моделей (`Base.metadata.create_all`) и расширяет `alembic_version.version_num` до 64; `001–013` — no-op с сохранёнными `revision/down_revision`; `014` — идемпотентная доводка; `015` — бэкфилл версий; `016` — `inspection_photos.checksum` + unique `(answer_id, checksum)`; `017` — `system_settings.setting_type` из ENUM в VARCHAR(32); `018` — удаление неиспользуемой `registration_requests.password_salt`; `019_answer_client_id` — `inspection_item_answers.client_answer_id` + unique `(inspection_checklist_id, client_answer_id)`; `020_biometric_devices` — таблица биометрических устройств. **Новые миграции начинать с `021`.** Не редактировать `000`.
2. **`migrations/env.py`** всегда берёт URL из `DATABASE_URL` (приоритет над `alembic.ini`) и создаёт расширение `uuid-ossp` перед миграциями.
3. **Тесты backend:** `backend/tests/conftest.py` создаёт `inspectra_test` подключением к `postgres`, схему — `create_all`, движок `NullPool`, перед каждым тестом `TRUNCATE`, подменяет `get_db` (с commit в teardown), сбрасывает rate-limit счётчики. Запуск: `cd backend; python -m pytest -q` (на хосте установлены зависимости; в контейнере каталог `tests` не смонтирован).
4. **Ошибки API:** единый формат `{"error": {"code", "message", "status", "details"}}` для `HTTPException`, `APIError`, `RequestValidationError`, `IntegrityError` (409) и `Exception` (детали только при `debug`). На фронтенде `getApiErrorMessage`/`normalizeApiError` в `src/api/client.ts`.
5. **Токены:** claim `pv` = первые 16 hex от `sha256(password_hash)`. `get_current_user_full` и `/auth/refresh` сверяют `pv`; смена пароля автоматически убивает все сессии без изменения схемы.
6. **Оценка:** `backend/src/core/scoring.py`, `frontend-web/src/utils/score.ts`, `inspectra_mobile/lib/core/scoring.dart`. Менять формулу только во всех трёх местах и в тестах.
7. **Дашборд:** агрегаты (`total_inspections`, `violations_count`, `avg_score`, `inspections_by_status`) общие для всех авторизованных; `recent_inspections` фильтруется по scope. Продуктовое требование: «дашборд общий, вглубь — только куда есть доступ».
8. **Организации:** список и дерево доступны не-админам в пределах scope (из роли или через предприятие); запись только admin; удаление возвращает 409 с перечислением предприятий/чек-листов; `SubDepartmentCreate.enterprise_id` необязателен, `coordinator` может создавать подразделения в своём предприятии.
9. **Локальная БД/данные:** `.gitignore` дополнен `login.json`, `response.json`, `*.sqlite`, `backups/`. Дампы перед миграциями: `backups/pre_014.dump`, `backups/inspectra_before_rotation.dump` (в git не попадают).
10. **Живой стек:** backend/worker/beat/frontend пересобираются командой `docker compose up -d --build backend celery-worker celery-beat frontend`, проверка `curl.exe -s http://localhost:8000/health` → `{"status":"ok","database":"ok"}`. У `celery-beat` есть `DATABASE_URL`, `JWT_SECRET`, `MINIO_*`; healthcheck worker — `celery inspect ping`, у beat healthcheck отключён. После изменения `backend/src/workers/*` пересобирать worker/beat.
11. **Отчёты и уведомления:** `report_gen` сохраняет PPTX/JSON в MinIO (`reports/weekly/`, `reports/monthly/`) и метаданные в `system_settings` (`report_latest_weekly`, `report_latest_monthly`); уведомления выключены `NOTIFICATIONS_ENABLED=false` и при включении требуют SMTP_* / FCM_SERVER_KEY.
12. **Медиа:** `MAX_PHOTO_SIZE_MB=10`, `MAX_PHOTOS_PER_ANSWER=10`, только JPEG/PNG/WebP по магическим байтам; `InspectionPhoto.file_url` для новых записей хранит object key, старые URL поддерживаются `extract_object_name`. При загрузке повторного файла возвращается существующая запись (идемпотентность по `checksum`).
13. **Офлайн mobile:** `AppDatabase` schemaVersion 2 (данные привязаны к `userId`, очищаются при смене/выходе пользователя); `SyncQueue` — единая очередь ответов/фото с `client_answer_id` (idempotency), `base_updated_at` (409 + выбор «локальное/серверное»), backoff до 30 минут и статусом `failed` после 5 попыток. `ChecklistFillerScreen` — cache-first + фоновая догрузка.
14. **Web-тесты:** Vitest + jsdom + Testing Library (`npm test`), тесты лежат в `frontend-web/src/test/`. `getVisibleNavItems` экспортируется из `AppLayout.tsx` для теста ролей.
15. **Биометрия:** `backend/src/core/biometric_crypto.py` (проверка P-256 SPKI и подписи), `models/biometric.py`, `biometric_devices`; Android Keystore MethodChannel в `MainActivity.kt`; `lib/core/auth/biometric_service.dart`; device_id и флаг включения в `TokenStorage` (не удаляются при logout). Смена пароля удаляет устройства. Фото-правило: обязательность фото только по `photo_required_yes` (для `pass`) и `photo_required_no` (для `fail`) на backend, web и mobile (`lib/core/photo_rules.dart`).

### Что осталось незакоммиченным (проверить перед продолжением)

- Все правки продолжения 2026-12-14 не закоммичены (см. `git status`): backend (`workers/`, `media.py`, `media_service.py`, `config.py`, `models/inspection.py`, `models/registration_request.py`, `api/v1/{media,inspections,users,registration}.py`, миграции `016–018`, `tests/`), `frontend-web/src/**`, `docker-compose.yml`, этот файл.
- `inspectra_mobile/lib/features/checklists/answer_tile.dart` — пользовательские правки (`ValueKey` для полей и колонки комментария), не трогались.
- `inspectra_mobile/lib/features/checklists/checklist_filler_screen.dart` — пользовательские правки (контроллеры комментариев) **плюс** импорт и использование `calculateScore`; не трогались. **Перед Phase 7 нужно решить судьбу этих правок.**
- `frontend-web/dist/`, `inspectra_mobile/devtools_options.yaml`, `inspectra_mobile/screenshots/` — артефакты.
- Изменённые `.pyc` остаются в индексе (REPO-01).
- Рабочая dev-БД: применены миграции до `020_biometric_devices` (бэкапы `backups/pre_019.dump`, `backups/pre_020.dump`); в `system_settings` появились `report_latest_weekly` и `report_latest_monthly` от проверочных запусков; в MinIO лежат `reports/weekly/weekly_report_20261203.pptx` и `reports/monthly/inspector_reports_2026_11.json`.

### Следующие шаги (в порядке приоритета)

1. ~~**Phase 7 — мобильный офлайн (OFF-01/02/03/04).**~~ Выполнено 2026-12-15 (см. статус выше). Правки пользователя в `answer_tile.dart` и `checklist_filler_screen.dart` сохранены.
2. ~~**Phase 9.5 + 9.7 — web: правила заполнения и тесты.**~~ Выполнено 2026-12-15: `answered_count`/`total_items` в API инспекции, блокировка завершения, 409, Vitest + Testing Library.
3. ~~**Phase 2.5 — биометрия.**~~ Выполнено 2026-12-15 (через подпись challenge ключом Android Keystore; iOS-подпись — отдельная задача, кнопка не показывается).
4. **Phase 2.4 — self-service сброс пароля.** Админский сброс готов; если продукт требует самостоятельное восстановление — письмо со ссылкой/кодом (нужен SMTP и одноразовый токен).
5. **P2 — CI, наблюдаемость, репозиторий, документация.**
   - CI-01: GitHub Actions (pytest, tsc, build, flutter analyze/test, alembic upgrade на пустой БД, docker build).
   - OBS-01: audit log, структурированные логи, метрики.
   - REPO-01: убрать `.pyc` из индекса (`git rm -r --cached` по `__pycache__`), разобраться с `${APPDATA}/npm` (234 файла), `.gigacode` (216 файлов), логами; `frontend-web/Dockerfile` зависит от `public/*.apk` (DEP-01).
   - DOC-01: привести `PROGRESS.md`, `PLANS.md`, `product-spec.md`, `architectural-design.md` в соответствие с кодом; зафиксировать ответы на открытые вопросы из раздела 20 в ADR.
   - Production (Phase 12): HTTPS/HSTS/CSP, приватные порты, бэкапы, healthcheck-алерты, лимиты контейнеров.

### Команды быстрой проверки

```powershell
# backend-тесты (на хосте)
cd backend; python -m pytest -q

# пересборка после правок backend/web
docker compose up -d --build backend celery-worker celery-beat frontend
docker compose ps
curl.exe -s http://localhost:8000/health

# миграции в контейнере
docker compose exec -T backend alembic current   # ожидается 019_answer_client_id (head)
docker compose exec -T backend alembic heads
docker compose exec -T backend alembic history | Select-Object -First 12

# web
cd frontend-web; npx tsc --noEmit; npm test; npm run build

# mobile
cd inspectra_mobile; flutter analyze; flutter test

# список зарегистрированных Celery-задач (6 задач, без photo_sync)
docker compose exec -T backend python -c "from src.workers.app import app; print(sorted(t for t in app.tasks if not t.startswith('celery.')))"
```

### Важные предупреждения

- Не запускать `git reset --hard`, `git clean -fd`, не удалять пользовательские правки в mobile без подтверждения.
- Не возвращать секреты в `docker-compose.yml`; `.env` и `backend/.env` не коммитить. После правок секретов пересобирать `celery-worker` и `celery-beat` — иначе они упадут на fail-fast `JWT_SECRET`.
- Тесты используют только `inspectra_test`; не направлять их на рабочую `inspectra`.
- При добавлении миграции помнить: `000_full_schema` — baseline, `001–013` — no-op; новые ревизии продолжать от `018` с учётом `alembic_version.version_num VARCHAR(64)`.
- Медиа: не возвращать SVG и не доверять `Content-Type`; тип определяется `detect_image_mime` по байтам. `file_url` новых фото — object key, а не URL.
- Уведомления: по умолчанию `NOTIFICATIONS_ENABLED=false`. Не возвращать `{"status":"sent"}`, если сообщение реально не отправлено.
- Дашборд должен оставаться общим по агрегатам: не фильтровать `inspections_by_status`/`total` по scope, иначе инспектор снова увидит «дашборд из одной инспекции».

---

## 0. Как пользоваться этим файлом

1. Прочитайте разделы 1–4 полностью, прежде чем менять код.
2. Выполните Phase 0: зафиксируйте состояние репозитория и окружения.
3. Работайте фазами по порядку. Внутри фазы задачи можно брать параллельно, если они не конфликтуют по файлам.
4. Для каждой задачи есть: проблема, доказательство в коде, что сделать, критерии приёмки и проверка. Не считайте задачу выполненной, пока критерии приёмки не подтверждены.
5. После каждой фазы запускайте проверки из раздела 4 и обновляйте чек-лист в этом файле.
6. Не начинайте P1-задачи, пока не закрыты P0-задачи фаз 1–5: доступ, аутентификация, маршруты, миграции и целостность чек-листов. Иначе исправления будут наслаиваться на небезопасную основу.

---

## 1. Контекст проекта

Inspectra — система инспекций производственной безопасности.

| Компонент | Технологии | Точка входа |
|---|---|---|
| Backend | Python 3.11/3.12, FastAPI, SQLAlchemy 2 async, Alembic, PostgreSQL, Redis, MinIO, Celery | `backend/src/main.py` |
| Web | React 18, TypeScript, Vite, MUI, React Query, Zustand | `frontend-web/src/main.tsx` |
| Mobile | Flutter/Dart, Dio, Provider, Drift/SQLite, flutter_secure_storage | `inspectra_mobile/lib/main.dart` |
| Infra | Docker Compose, nginx, MinIO, Redis, PostgreSQL, Celery worker/beat | `docker-compose.yml`, `DEPLOY.md` |

Основные каталоги:

- `backend/src/api/v1/` — HTTP-эндпоинты.
- `backend/src/models/` — SQLAlchemy-модели.
- `backend/src/schemas/` — Pydantic-схемы.
- `backend/src/services/`, `backend/src/repositories/` — задуманный слой бизнес-логики; сейчас большая часть не используется.
- `backend/migrations/` — Alembic и ручные SQL-файлы.
- `frontend-web/src/api/` — клиенты API.
- `frontend-web/src/pages/` — страницы.
- `inspectra_mobile/lib/data/` — локальная БД, репозитории, API-клиенты.
- `inspectra_mobile/lib/features/` — экраны и сценарии.

### Важно: документация устарела

`PROGRESS.md`, `PLANS.md`, `product-spec.md`, `architectural-design.md` содержат полезный замысел, но расходятся с кодом:

- мобильное приложение уже на Flutter, а не «пустой проект» и не React Native;
- модуль планирования удалён;
- часть заявленных отчётов, актов, уведомлений и версионирования не реализована;
- в `PROGRESS.md` опубликованы тестовые логины и пароли.

Источником истины считается код и фактическая схема БД. Перед выводами проверяйте реализацию.

---

## 2. Исходное состояние и уже известные дефекты

На момент составления плана:

- `git status` показывает незакоммиченные изменения, в том числе:
  - `backend/src/api/v1/media.py`;
  - `inspectra_mobile/lib/data/local/app_database.dart`;
  - `inspectra_mobile/lib/features/auth/login_screen.dart`;
  - `inspectra_mobile/lib/features/checklists/answer_tile.dart`;
  - `inspectra_mobile/lib/features/checklists/checklist_filler_screen.dart`;
  - `inspectra_mobile/lib/features/photos/photo_section.dart`;
  - `inspectra_mobile/lib/features/sync/sync_service.dart`;
  - изменённые `.pyc`-файлы.
- В `.git/config` удалённый репозиторий содержит встроенный GitHub PAT. Токен нельзя выводить в чат, логи или коммиты; его нужно отозвать.
- `docker-compose.yml` содержит жёстко заданные JWT-секрет, пароль PostgreSQL и MinIO.
- `npx tsc --noEmit` в `frontend-web` даёт около 90 ошибок типов.
- `app.tasks` после импорта Celery не содержит ни одной прикладной задачи.
- Часть backend-модулей не импортируется: `src.services.export_service` (неверный импорт), `src.api.v1.registration` при прямом импорте (циклический импорт).
- `.pytest_cache/lastfailed` содержит 18 упавших тестов; smoke-тесты ожидают устаревшие форматы ответов.
- Проверка сопоставления маршрутов Starlette подтверждает: `GET /api/v1/users/me` матчится маршрутом `/{user_id}`, а не `/me`.

### Реестр основных дефектов

| ID | Приоритет | Кратко | Где смотреть |
|---|---|---|---|
| SEC-01 | P0 | Секреты в `docker-compose.yml`, `.env.example`, истории/документации | `docker-compose.yml:9,41,67,92`; `PROGRESS.md:534-535` |
| SEC-02 | P0 | GitHub PAT в `.git/config` | локальная конфигурация git |
| AUTH-01 | P0 | Нет типа JWT; refresh не проверяет blacklist; logout не отзывает сессию | `backend/src/services/auth_service.py:159-221`; `backend/src/core/security.py:35-46` |
| AUTH-02 | P0 | `/users/me` перехватывается `/{user_id}` → 500 | `backend/src/api/v1/users.py:83,139,207,216` |
| AUTH-03 | P1 | Биометрический вход небезопасен и неработоспособен | `auth_service.py:331-413`; `auth_repository.dart:97-110` |
| RBAC-01 | P0 | Любой авторизованный пользователь читает/меняет/удаляет любые инспекции и ответы | `backend/src/api/v1/inspections.py:123-954` |
| RBAC-02 | P0 | Любой авторизованный пользователь управляет чек-листами и типами | `backend/src/api/v1/checklists.py:346-682`; `checklist_types.py:58-117` |
| RBAC-03 | P0 | Нет фильтрации отчётов, предприятий и подразделений по scope | `backend/src/api/v1/reports.py`; `organizations.py:32-56,261-409` |
| DB-01 | P0 | Модели и Alembic расходятся; часть колонок создаётся только ручным SQL | `backend/src/models/inspection.py:21-30`; `backend/migrations/versions/008_*.py`; `backend/migrations/migration_007_inspection_no.sql` |
| DB-02 | P0 | Entrypoint не запускает миграции; Dockerfile и entrypoint запускают разные серверы | `backend/docker-entrypoint.sh`; `backend/Dockerfile:50-63` |
| DATA-01 | P0 | Редактирование чек-листа удаляет пункты, использованные в старых инспекциях; история искажается | `checklists.py:436-518`; `inspections.py:188-195,571-581` |
| BIZ-01 | P1 | Не проверяются обязательные комментарии, Н/П, фото, полнота перед завершением | `inspections.py:711-892`; `InspectionDetailPage.tsx:126-129` |
| BIZ-02 | P1 | Три разные формулы score | `inspections.py:64-82`; `ChecklistFiller.tsx:199-202`; `checklist_filler_screen.dart:216-220` |
| OFF-01 | P1 | Офлайн-режим не читает кэш вопросов: `forceRefresh: true` | `checklist_filler_screen.dart:99-103` |
| OFF-02 | P1 | `SyncQueue` не используется, нет backoff/идемпотентности/конфликтов | `sync_service.dart:64-120`; `app_database.dart:317-361` |
| OFF-03 | P1 | Локальная БД общая для всех пользователей устройства | `app_database.dart`; `auth_repository.dart:80-90` |
| WRK-01 | P1 | Celery-задачи не регистрируются | `backend/src/workers/app.py:24`; `workers/__init__.py` |
| WRK-02 | P1 | `report_gen` использует `engine.begin()` как сессию и lazy-load | `backend/src/workers/report_gen.py:32-52` |
| FE-01 | P1 | Множество ошибок TypeScript, `any`, отладочные `console.log` | `frontend-web/src/**` |
| FE-02 | P1 | Сессия сбрасывается при истёкшем access-токене, хотя refresh ещё валиден | `frontend-web/src/stores/authStore.ts:52-58` |
| FE-03 | P1 | Профиль отправляет поля, которых нет в backend | `ProfilePage.tsx:119-124`; `schemas/user.py` |
| FE-04 | P1 | Редактор чек-листа не сохраняет `type_code` и `is_active` | `ChecklistEditorPage.tsx:461-507`; `schemas/checklist.py:160-165` |
| MEDIA-01 | P1 | Разрешён SVG и нет ограничения размера на уровне приложения | `backend/src/api/v1/media.py:85-112,183-189` |
| DEP-01 | P1 | Docker-сборка фронтенда зависит от игнорируемых APK | `frontend-web/Dockerfile`; `.gitignore` |
| REPO-01 | P2 | В индексе `.pyc`, `${APPDATA}/npm/node_modules`, `.gigacode`, логи, артефакты | git index |
| TEST-01 | P2 | Тесты устарели/падают, `conftest.py` пустой | `backend/tests/` |
| CI-01 | P2 | Нет CI-пайплайна | репозиторий |
| OBS-01 | P2 | Нет audit log, структурированных логов, метрик | backend |
| DOC-01 | P2 | Документация противоречит коду | `*.md` |

---

## 3. Жёсткие ограничения для исполнителя

1. Не выполнять `git reset --hard`, `git clean -fd`, `git push --force`, удаление БД или массовое перезаписывание файлов без явного подтверждения пользователя.
2. Не коммитить `.env`, токены, пароли, ключи, дампы БД и персональные данные.
3. Не выводить в чат содержимое `.git/config`, `.env`, `PROGRESS.md` с паролями и другие секреты. При необходимости маскировать.
4. Не откатывать незакоммиченные изменения пользователя. Сначала выяснить, что из них является текущей работой, а что мусором.
5. Не делать масштабную переписку всего проекта. Двигаться инкрементально, сохраняя работающие сценарии.
6. Любое изменение API согласовывать с frontend/mobile или делать обратно совместимым.
7. Для каждого исправления добавлять или обновлять тест. Если тест невозможен, явно указать причину и ручной сценарий проверки.
8. Не считать документацию доказательством реализации. Проверять код, схему БД и фактическое поведение.
9. Перед изменением схемы БД сделать дамп/бэкап и проверить миграцию на копии.
10. Секреты и PAT считать скомпрометированными до подтверждения обратного.

---

## 4. Definition of Done и обязательные проверки

### 4.1 Глобальный Definition of Done

Проект можно считать исправленным по этому плану, когда одновременно выполнено:

- все P0-задачи закрыты и подтверждены тестами;
- `alembic upgrade head` на пустой PostgreSQL создаёт схему, с которой приложение работает;
- любой пользователь видит и меняет только разрешённые ему данные; это подтверждено матрицей тестов;
- refresh/logout/смена пароля реально отзывают сессии;
- `/users/me` работает и покрыт тестом;
- редактирование чек-листа не меняет исторические инспекции;
- обязательные правила ответов и завершения проверяются на сервере;
- офлайн-сценарий мобильного приложения проверен без сети;
- Celery-задачи зарегистрированы и выполняются;
- `npx tsc --noEmit`, backend-тесты, `flutter analyze` и сборки проходят в CI;
- чистый `git clone` собирается через Docker без локальных APK и без секретов в репозитории;
- документация приведена в соответствие с кодом.

### 4.2 Команды проверки

Backend:

```bash
cd backend
python -m venv .venv
# Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn src.main:app --reload
pytest -q
```

База и инфраструктура:

```bash
docker compose up -d postgres redis minio
cd backend
alembic current
alembic heads
alembic upgrade head
```

Frontend:

```bash
cd frontend-web
npm ci
npm run dev
npx tsc --noEmit
npm run build
```

Mobile:

```bash
cd inspectra_mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Полный стек:

```bash
docker compose up -d --build
docker compose ps
docker compose logs -f backend
```

Проверка задач Celery:

```bash
cd backend
python -c "from src.workers.app import app; print([t for t in app.tasks if not t.startswith('celery.')])"
```

Ожидаемый результат после исправления: в списке есть задачи `workers.report_gen.*`, `workers.notification.*`, `workers.photo_sync.*`.

---

## 5. Матрица доступа (предлагаемая политика)

Перед реализацией подтвердить с продуктом. Если продукт не уточняет, использовать эту матрицу как безопасный минимум.

| Ресурс | admin | scheduler | coordinator | inspector |
|---|---|---|---|---|
| Пользователи, регистрация, настройки | полный | нет | нет | нет |
| Организации | полный | чтение | чтение своей организации | чтение |
| Предприятия/подразделения | полный | чтение | чтение и изменение в своём предприятии | чтение |
| Типы чек-листов | полный | чтение | чтение | чтение |
| Шаблоны чек-листов | полный | чтение | чтение | чтение |
| Инспекции | все | чтение отчётов по организации | все в своём предприятии | только свои |
| Ответы/фото | все | чтение | чтение/проверка в своём предприятии | только свои инспекции |
| Отчёты/дашборд | все | по своей организации | по своему предприятию | только свои показатели |

Правила:

- `admin` определяется только ролью `admin`, а не значением `scope_level`.
- `scope_level = admin` у неадминистративной роли не должен давать прав.
- Проверка ролей должна идти по данным БД, а не только по claims токена, чтобы отзыв ролей действовал без ожидания истечения access-токена.
- Для объектов без явного `organization_id`/`enterprise_id` (например, ответ) доступ вычисляется через цепочку `answer → inspection_checklist → inspection`.
- Ошибка доступа: `403` для аутентифицированного пользователя, `404` допустим для сокрытия существования объекта, `401` только при отсутствии/недействительности токена.

---

## 6. Phase 0 — Подготовка и безопасность рабочего места

### 0.1 Зафиксировать baseline

- [ ] Выполнить `git status`, `git log --oneline -10`, `git diff --stat`.
- [ ] Выяснить у пользователя судьбу незакоммиченных изменений. Не откатывать их.
- [ ] Создать рабочую ветку, например `fix/remediation-p0`.
- [ ] Зафиксировать текущие результаты проверок в отдельном файле или в PR-описании.
- [ ] Сделать дамп текущей БД перед любыми миграциями.

Критерий: есть ветка, дамп БД и список незакоммиченных файлов, которые нельзя терять.

### 0.2 Инцидент с секретами

- [ ] Отозвать GitHub PAT, обнаруженный в `.git/config`, и перевыпустить его.
- [ ] Заменить URL remote на вариант без токена, например через credential helper или SSH.
- [ ] Ротировать JWT_SECRET, пароль PostgreSQL, пароль MinIO.
- [ ] Убрать жёстко заданные секреты из `docker-compose.yml`; использовать `${VAR}` и `.env`, которого нет в git.
- [ ] Проверить историю git на секреты. Если секрет попадал в коммиты, считать его скомпрометированным и ротировать, даже если история будет переписана.
- [ ] Удалить реальные логины/пароли из `PROGRESS.md`, заменить на «см. защищённый менеджер секретов».
- [ ] Добавить проверку при старте backend: если `JWT_SECRET` равен дефолтному/пустому/короткому — падать с понятной ошибкой.

Критерий: в репозитории и compose нет действующих секретов; приложение не стартует с дефолтным JWT-секретом.

### 0.3 Воспроизводимое окружение

- [ ] Поднять Postgres/Redis/MinIO через Docker Compose.
- [ ] Создать venv, установить `backend/requirements.txt`.
- [ ] Зафиксировать `alembic current`, `alembic heads`, вывод `\d inspections`, `\d user_roles`.
- [ ] Проверить, какие таблицы/колонки реально есть и чего не хватает относительно моделей.
- [ ] Зафиксировать версии Python/Node/Flutter, чтобы новый чат работал в том же окружении.

Критерий: есть отчёт «модель → фактическая БД → расхождение».

---

## 7. Phase 1 — P0: разграничение доступа

### 1.1 Ввести единые зависимости авторизации

Файл: `backend/src/api/deps.py`.

- [ ] Добавить `get_current_user_full` как основной источник пользователя и ролей из БД (уже есть, но использовать везде).
- [ ] Добавить функцию вычисления эффективного scope по ролям и `require_roles(...)`.
- [ ] Добавить `ensure_inspection_access(db, user, inspection, write=False)`.
- [ ] Добавить `ensure_checklist_manage_access(user)` (admin only, если продукт не разрешит иное).
- [ ] Добавить `ensure_org_access(user, organization_id)` и `ensure_enterprise_access(user, enterprise_id)`.
- [ ] Не доверять `scope_level` из токена для критичных проверок: загружать роли из БД или проверять `token_version`.
- [ ] Для `admin` разрешать всё; для остальных — только по матрице.

Критерий: есть один набор функций, который используют все ресурсные эндпоинты; нет эндпоинтов, где проверка роли написана вручную и по-разному.

### 1.2 Закрыть инспекции

Файл: `backend/src/api/v1/inspections.py`.

- [ ] `GET /inspections` — фильтровать по scope: admin всё, coordinator/scheduler по организации/предприятию, inspector только `primary_inspector_id == user.id` (и, если нужно, `secondary_inspector_id`).
- [ ] `GET /inspections/{id}` — `ensure_inspection_access`.
- [ ] `POST /inspections` — запретить создание вне доступного предприятия; `primary_inspector_id` по умолчанию текущий пользователь, но admin/coordinator может назначить другого.
- [ ] `PATCH /inspections/{id}` — только владелец/координатор/admin; ограничить допустимые переходы статусов.
- [ ] `POST /{id}/start`, `POST /{id}/complete` — только владелец/координатор/admin; завершать только из `in_progress`.
- [ ] `DELETE /{id}` — только admin или владелец в допустимом статусе; лучше сделать архивирование вместо физического удаления.
- [ ] `GET /{id}/checklists/{checklist_id}/questions` — проверять доступ к инспекции.
- [ ] `POST /checklists/{checklist_id}/answers` — проверять доступ к инспекции и право редактировать (только `in_progress`).
- [ ] `GET/POST /inspections/enterprises`, `/departments` — либо закрыть admin/coordinator, либо удалить как дублирующие `organizations`.

Критерий: инспектор A не может прочитать, изменить, завершить или удалить инспекцию инспектора B; координатор не видит чужое предприятие; admin видит всё.

### 1.3 Закрыть чек-листы и типы

Файлы: `backend/src/api/v1/checklists.py`, `checklist_types.py`.

- [ ] Чтение чек-листов/типов — все авторизованные, но с учётом scope (если шаблоны привязаны к организации).
- [ ] Создание/изменение/удаление шаблонов — только admin (или отдельная роль методиста, если появится).
- [ ] Создание/изменение/удаление типов — только admin.
- [ ] Удаление типа, используемого чек-листами, должно возвращать `409`, а не падать по FK.
- [ ] `GET /checklists` не должен отдавать неактивные шаблоны обычным пользователям; `total` должен соответствовать фильтру.

Критерий: инспектор получает `403` на `POST/PUT/DELETE /checklists` и `/checklist-types`.

### 1.4 Закрыть организации, предприятия и подразделения

Файл: `backend/src/api/v1/organizations.py`.

- [ ] `GET /organizations/enterprises` и `GET /enterprises/` — фильтровать по доступным организациям/предприятиям, либо оставить только admin/coordinator.
- [ ] `GET /organizations/{id}/enterprises` — проверять доступ к организации.
- [ ] `GET /organizations/enterprises/{id}/departments` — проверять доступ к предприятию.
- [ ] Создание/изменение/удаление — `ensure_org_access`/`ensure_enterprise_access`.
- [ ] Убрать дублирующие эндпоинты создания предприятий из `inspections.py` или закрыть их admin.

Критерий: пользователь одной организации не получает список предприятий/подразделений другой.

### 1.5 Закрыть отчёты и дашборд

Файл: `backend/src/api/v1/reports.py`.

- [ ] `GET /reports/weekly/{week_start}` — фильтровать инспекции по scope.
- [ ] `GET /reports/monthly/inspector/{id}` — inspector только себя; coordinator — своих инспекторов; admin — всех.
- [ ] `GET /reports/dashboard/summary` — фильтровать по scope и использовать его на фронтенде вместо клиентского расчёта.
- [ ] Согласовать период отчёта: в ТЗ четверг–среда, в API понедельник–воскресенье. Выбрать один и покрыть тестом.

Критерий: отчёты не содержат данных чужих организаций.

### 1.6 Тестовая матрица доступа

- [ ] Добавить интеграционные тесты: admin, scheduler, coordinator, inspector, пользователь без роли.
- [ ] Проверить для каждого ресурса: список, чтение, создание, изменение, удаление.
- [ ] Проверить горизонтальную изоляцию: inspector A против inspector B, организация A против организации B.
- [ ] Проверить, что `scope_level=admin` у роли `inspector` не даёт admin-прав.

Критерий: матрица тестов зелёная; при ослаблении любой проверки тест падает.

---

## 8. Phase 2 — P0: аутентификация и сессии

### 2.1 Типы и claims JWT

Файлы: `backend/src/core/security.py`, `backend/src/services/auth_service.py`.

- [ ] Добавить в access-токен `typ: "access"`, `jti`, `iat`.
- [ ] Добавить в refresh-токен `typ: "refresh"`, `jti`, `iat`.
- [ ] В `get_current_user` требовать `typ == "access"`.
- [ ] В `/auth/refresh` требовать `typ == "refresh"`.
- [ ] Добавить `ver` (token version) или `sessions_invalid_after` для отзыва всех сессий пользователя.
- [ ] Проверять `sub` как UUID и существование активного пользователя.

Критерий: refresh-токен не принимается как Bearer access; access-токен не принимается в `/auth/refresh`.

### 2.2 Blacklist и logout

Файл: `backend/src/services/auth_service.py`, `backend/src/core/token_blacklist.py`.

- [ ] `/auth/refresh` должен проверять blacklist до выдачи новой пары.
- [ ] `/auth/logout` должен отзывать refresh-токен и, по возможности, текущий access (через `jti`/`ver`).
- [ ] При ротации refresh старый токен добавлять в blacklist с реальным `exp`, а не фиксированными 7 днями.
- [ ] Blacklist хранить в Redis с TTL (для production) или в БД; in-memory оставить только для тестов/локальной разработки.
- [ ] Обеспечить работу при нескольких воркерах: либо Redis, либо sticky single-instance, но последнее не считать production-решением.
- [ ] При смене пароля, деактивации пользователя и изменении ролей инвалидировать все сессии (увеличить `ver`).

Критерий: после logout refresh-токен возвращает `401`; после смены пароля старые токены не работают; после рестарта отозванные токены остаются отозванными.

### 2.3 Rate limiting

Файл: `backend/src/core/rate_limiter.py`, `backend/src/api/v1/auth.py`.

- [ ] Ключ делать `IP + email`, чтобы один IP не блокировал всех пользователей.
- [ ] Настроить доверие `X-Forwarded-For` только для известного прокси.
- [ ] Подключить `registration_limiter` к публичной заявке на регистрацию.
- [ ] Добавить лимит на `refresh` и биометрические попытки.
- [ ] Вернуть `Retry-After` и понятный JSON.

Критерий: 5 неудачных попыток для одного email не блокируют вход другому email; заявки на регистрацию нельзя спамить бесконечно.

### 2.4 Пароли и восстановление доступа

- [x] Увеличить минимальную длину и добавить проверку сложности/запрещённых паролей. (Политика уже в `core/security.py`.)
- [x] Добавить сброс пароля администратором или self-service reset (если требуется продуктом). (Админский `POST /users/{id}/reset-password`; self-service не реализован.)
- [x] Не хранить пароли в заявке дольше необходимого; после одобрения/отклонения очищать или удалять заявку.
- [x] Убрать `password_salt` из модели, если он не используется. (Миграция `018`.)

Критерий: пользователь, забывший пароль, может восстановить доступ без ручного изменения БД; пароли соответствуют политике.

### 2.5 Биометрия

Файлы: `auth_service.py`, `auth_repository.dart`, мобильный UI.

- [x] До реализации нормальной схемы отключить публичный `/auth/biometric/login` feature-флагом или удалить. (флаг сохранён, по умолчанию теперь включён после реализации)
- [x] Если функция нужна: использовать challenge, подписанный ключом устройства (Android Keystore), а не `device_id + timestamp`. (Android; iOS Secure Enclave пока не реализован)
- [x] Проверять nonce на сервере, не принимать повторное использование. (challenge одноразовый в БД)
- [x] Исправить единицы timestamp и формат challenge. (формат `inspectra-biometric-v1:{device_id}:{nonce}`, TTL 60 с)
- [x] Добавить UI или удалить мёртвый код `local_auth`. (включение в профиле, вход по биометрии на экране логина)

Критерий: без криптографического доказательства устройства вход невозможен; функция либо работает, либо полностью выключена.

---

## 9. Phase 3 — P0: маршруты и контракты API

### 3.1 Починить `/users/me`

Файл: `backend/src/api/v1/users.py`.

- [ ] Перенести `GET /me`, `PUT /me`, `POST /me/change-password` выше `/{user_id}`.
- [ ] Либо вынести self-service в отдельный роутер `/profile`, чтобы статические и динамические пути не пересекались.
- [ ] Типизировать `user_id` как `UUID` в path, чтобы невалидный UUID давал `422`, а не `500`.
- [ ] Добавить тесты `GET /users/me`, `PUT /users/me`, `POST /users/me/change-password`.

Критерий: профиль читается и сохраняется; `/users/not-a-uuid` возвращает `422/404`, а не `500`.

### 3.2 Аудит коллизий маршрутов

- [ ] Проверить все статические пути, объявленные после динамических: `/users/me`, `/inspections/enterprises`, `/inspections/departments`, `/organizations/tree`, `/checklists/safety-rules`.
- [ ] Добавить тест, который проверяет, что статические пути не матчатся динамическими.
- [ ] Зафиксировать OpenAPI-снимок и сравнивать в CI.

Критерий: нет маршрутов, которые недостижимы из-за порядка объявления.

### 3.3 Единый формат ошибок

- [ ] Определить один формат: `{"error": {"code", "message", "details", "status"}}` или `{"detail": ...}`.
- [ ] Привести `APIError` и `HTTPException` к одному виду.
- [ ] На фронтенде извлекать сообщение из `error.response.data`.
- [ ] Не отдавать stack trace и `str(exc)` в production.

Критерий: пользователь видит понятное сообщение; в production нет внутренних деталей.

### 3.4 Согласовать формы ответов

- [ ] Решить, `GET /inspections` отдаёт список или `{items,total}`; привести API, тесты, frontend и mobile к одному варианту.
- [ ] Убрать «двойные» поля: `type`/`type_code`, `checklist_type`/`checklist_type_code`, `number`/`inspection_no`.
- [ ] Обновить TypeScript-типы и Dart-модели.

Критерий: нет клиентского кода, который поддерживает два несовместимых формата «на всякий случай».

---

## 10. Phase 4 — P0: схема БД и миграции

### 4.1 Инвентаризация

- [ ] Сравнить каждую модель с фактической БД.
- [ ] Составить таблицу: модель, поле, есть ли в БД, тип, nullable, default.
- [ ] Отдельно проверить: `inspections.inspection_no`, `workplace`, `score`, `violations_count`, `source`, `organization_id`; `checklists.organization_id`; `user_roles.organization_id`, `department_id`, `scope_level`.
- [ ] Проверить enum-типы: `UserScopeLevel`, `UserRole`, `InspectionStatus`, `AnswerStatus`, `NAType`, `InspectionSource`.

### 4.2 Новая согласующая миграция

- [ ] Не редактировать уже применённые миграции.
- [ ] Создать новую миграцию `014_schema_reconciliation.py` (номер уточнить по `alembic heads`).
- [ ] Добавить отсутствующие колонки с `IF NOT EXISTS` или через проверку `inspector`.
- [ ] Добавить индексы и внешние ключи, где это безопасно.
- [ ] Заполнить существующие строки значениями по умолчанию перед `NOT NULL`.
- [ ] Убедиться, что down_revision корректен и нет нескольких head.
- [ ] При необходимости объединить ветки `007_*` через merge-ревизию.

Критерий: `alembic upgrade head` на пустой БД и на копии текущей БД проходит; приложение стартует и выполняет smoke-сценарий.

### 4.3 Entrypoint и Dockerfile

Файлы: `backend/docker-entrypoint.sh`, `backend/Dockerfile`.

- [ ] Entrypoint должен ждать PostgreSQL, выполнять `alembic upgrade head`, затем запускать приложение.
- [ ] Определиться с сервером: либо `uvicorn`, либо `gunicorn` с UvicornWorker; не смешивать.
- [ ] Если несколько воркеров, blacklist/rate limit/биометрия должны быть в Redis/БД.
- [ ] Добавить healthcheck, который проверяет не только процесс, но и БД.
- [ ] Логировать версию миграции при старте.

Критерий: `docker compose up` на чистой БД поднимает приложение с актуальной схемой без ручных команд.

### 4.4 Проверка миграций

- [ ] Прогнать upgrade → downgrade → upgrade на одноразовой БД.
- [ ] Проверить восстановление дампа.
- [ ] Добавить в CI шаг `alembic upgrade head` на пустой PostgreSQL.

Критерий: миграции воспроизводимы и не зависят от ручных SQL-файлов.

---

## 11. Phase 5 — P0: версионирование чек-листов и целостность истории

### 5.1 Выбрать модель

Рекомендуемый вариант: неизменяемые версии шаблона.

- При редактировании создаётся новая запись `Checklist` с `version + 1` и новыми `ChecklistSection/ChecklistItem`.
- Старая версия становится `is_active=false`, но остаётся доступной для чтения.
- `InspectionChecklist.checklist_id` всегда указывает на конкретную версию.
- В ответах можно дополнительно хранить снимок текста вопроса и нормативных ссылок в JSONB, чтобы отчёт не зависел от шаблона.

Альтернатива: снимок пунктов в момент инспекции без версионирования шаблона. Она проще, но хуже для повторного использования и аналитики. Выбор зафиксировать в ADR.

### 5.2 Миграция

- [ ] Добавить `checklist_id` в `inspection_checklists` как обязательный (после backfill).
- [ ] Добавить `version`/`parent_checklist_id`, если используется версионирование.
- [ ] Добавить в `inspection_item_answers` поля снимка: `question_snapshot`, `normative_snapshot` (JSONB) или эквивалент.
- [ ] Заполнить `checklist_id` существующих инспекций по `type_code` и дате.
- [ ] Заполнить снимки для уже завершённых инспекций.

### 5.3 Изменить API

Файлы: `checklists.py`, `inspections.py`.

- [ ] `PUT /checklists/{id}` не удаляет пункты; создаёт новую версию.
- [ ] Старые версии нельзя удалять, если на них ссылаются инспекции.
- [ ] `GET /inspections/{id}` берёт шаблон по `ic.checklist_id`, а не «последний по type_code».
- [ ] `GET .../questions` использует `ic.checklist_id`.
- [ ] При создании инспекции фиксируется конкретная версия шаблона.
- [ ] В UI показать версию шаблона.

### 5.4 Тесты

- [ ] Создать инспекцию на версии 1, заполнить, завершить.
- [ ] Отредактировать шаблон до версии 2.
- [ ] Убедиться, что старая инспекция показывает старые вопросы и нормативы.
- [ ] Создать новую инспекцию и убедиться, что она использует версию 2.
- [ ] Убедиться, что удаление старой версии, используемой инспекцией, запрещено.

Критерий: история инспекций иммутабельна; редактирование шаблона не меняет прошлые акты.

---

## 12. Phase 6 — P1: бизнес-правила ответов и завершения

### 6.1 Валидация схем

Файл: `backend/src/schemas/inspection.py`.

- [ ] Заменить `status: str` на `Literal["pass","fail","na"]` или enum.
- [ ] Заменить `na_subtype: str` на `Literal["not_required","no_data"]`.
- [ ] Валидировать `checklist_types` по таблице `checklist_types`.
- [ ] Типизировать UUID-поля как `UUID`, а не `str`.

### 6.2 Правила сохранения ответа

Файл: `backend/src/api/v1/inspections.py`.

- [ ] `fail` требует непустой комментарий.
- [ ] `na` требует `na_subtype`.
- [ ] `pass` не должен иметь `na_subtype`.
- [ ] Проверять, что `checklist_item_id` принадлежит шаблону этой инспекции.
- [ ] Запрещать редактирование, если инспекция не `in_progress`.
- [ ] Возвращать `422` с понятным сообщением, а не молчаливое предупреждение.

### 6.3 Правила завершения

- [ ] Завершение разрешено только из `in_progress`.
- [ ] Проверять, что отвечены все пункты всех чек-листов.
- [ ] Проверять обязательные фото по флагам и по `fail`.
- [ ] Проверять, что нет пустых комментариев у `fail`.
- [ ] Запрещать редактирование после `completed`/`archived`.
- [ ] Фиксировать `completed_at`, `score`, `violations_count` в одной транзакции.

### 6.4 Отмена ответа

- [x] Добавить явное удаление ответа или tombstone-статус. (`DELETE /inspections/checklists/{ic}/answers/{item_id}`)
- [ ] При «Отмене» в UI удалять ответ на сервере, а не только локально. (Backend готов; web/mobile UI и очередь sync ещё не используют.)
- [x] Пересчитывать score после удаления.
- [ ] Синхронизировать поведение web и mobile.

### 6.5 Единая формула score

- [ ] Зафиксировать формулу: например, `pass / (pass + fail) * 100`, `na` не входит в знаменатель.
- [ ] Реализовать одну функцию на backend и использовать её во всех местах.
- [ ] Обновить web и mobile, чтобы они не считали по-своему.
- [ ] Определить, считается ли `na/no_data` нарушением; если да — добавить в `violations_count` и отчётность.
- [ ] Покрыть тестами: все pass, все fail, смесь, только na, нет ответов.

### 6.6 Создание инспекции

- [ ] Проверять предприятие/подразделение/типы.
- [ ] Не добавлять `workspace` автоматически, если нет активного шаблона.
- [ ] Дать admin/coordinator возможность назначить инспектора.
- [x] Убрать гонку при генерации `inspection_no`: sequence/таблица counters или retry на unique violation. (`pg_advisory_xact_lock(1, year)` вокруг выдачи номера.)

---

## 13. Phase 7 — P1: офлайн-режим и мобильное приложение

### 7.1 Кэш вопросов

Файл: `checklist_filler_screen.dart`, `inspections_repository.dart`.

- [x] Убрать `forceRefresh: true` при открытии.
- [x] Сначала отдавать кэш, затем обновлять в фоне.
- [x] Показывать признак «данные из кэша» и время обновления.
- [x] Если кэша нет и сети нет — понятная ошибка с retry.

### 7.2 Изоляция пользователей

- [x] Добавить `userId` в локальные таблицы или отдельный файл БД на пользователя.
- [x] При logout/смене пользователя очищать или архивировать его локальные данные.
- [x] Не отправлять чужие `dirty`-ответы.
- [x] Добавить миграцию Drift `schemaVersion` и тест.

### 7.3 Очередь синхронизации

Файл: `sync_service.dart`, `app_database.dart`.

- [x] Использовать `SyncQueue` для ответов и фото; офлайн-создание инспекций добавлять только если продукт это подтвердит (см. раздел 20). (Инспекции не создаются офлайн.)
- [x] Добавить идемпотентный ключ (`client_answer_id`) и уникальный индекс на сервере. (миграция `019_answer_client_id`)
- [x] Реализовать backoff и `retry_count`; после лимита — `failed` с ручным retry.
- [x] Считать `failedAnswers`, не терять ошибки.
- [x] Отправлять только изменённые ответы, а не весь чек-лист.
- [x] Обеспечить, чтобы повторная отправка не создавала дубликаты.

### 7.4 Конфликты

- [x] Сервер сравнивает `updated_at`/версию.
- [x] При конфликте возвращать `409` с серверным состоянием.
- [x] Клиент показывает выбор: оставить локальное, серверное или объединить. (объединение не реализовано; выбор «локальное/серверное»)
- [ ] Зафиксировать политику в документации. (описать в ADR/DOC-01)

### 7.5 Запись в локальную БД

- [x] Await все операции `upsertLocalAnswer`.
- [x] Не терять изменения при быстром переключении ответов.
- [x] Добавить тест на последовательность «ответ → правка → sync → reload».

### 7.6 Фото

- [x] Очередь загрузки, повтор при ошибке.
- [x] Очистка локальных файлов после подтверждения сервером.
- [x] Ограничение количества и размера.
- [x] Не удалять локальное фото, пока сервер не подтвердил загрузку.

### 7.7 Проверка

- [x] `flutter analyze` без ошибок.
- [ ] Тест: выключить сеть, заполнить чек-лист, перезапустить приложение, включить сеть, синхронизировать. (автотесты БД/очереди есть; ручной сценарий на устройстве не проводился)
- [x] Тест: два пользователя на одном устройстве не видят данные друг друга. (`offline_sync_test.dart`)

---

## 14. Phase 8 — P1: Celery, отчёты, уведомления

### 8.1 Регистрация задач

- [x] Импортировать `report_gen`, `notification`, `photo_sync` в `workers/__init__.py` или настроить autodiscover на реальный модуль. (`photo_sync`-заглушка удалена, импортируются `notification` и `report_gen`.)
- [x] Проверить `app.tasks` после импорта.
- [x] Добавить тест, что список задач не пуст. (`tests/test_workers.py`)

### 8.2 Исправить генерацию отчётов

Файл: `backend/src/workers/report_gen.py`.

- [x] Использовать `async_sessionmaker`, а не `engine.begin()` как сессию.
- [x] Eager-load связи или делать отдельные запросы.
- [x] Закрывать engine.
- [x] Использовать timezone-aware даты.
- [x] Сохранять отчёт в MinIO/БД, а не только в `/tmp`. (`reports/...` + `system_settings.report_latest_*`)
- [ ] Определить доставку: email, ссылка в UI или оба варианта. (Остаётся продуктовым решением; сейчас отчёт лежит в MinIO, метаданные в БД.)

### 8.3 Уведомления

- [x] Реализовать FCM/SMTP или явно выключить задачи feature-флагом.
- [x] Не оставлять задачи, которые печатают в stdout и возвращают «sent».

### 8.4 Расписание

- [x] Согласовать период weekly (четверг–среда) с API. (Зафиксировано четверг–среда; API-отчёт `weekly` остаётся отдельным и требует сверки при изменении продукта.)
- [x] Проверить `celery beat` и часовой пояс.
- [x] Добавить smoke-тест запуска задачи на тестовой БД. (Тесты периодов, статистики и реестра задач; ручной запуск в контейнере.)

### 8.5 Photo sync

- [x] Либо реализовать загрузку локальных фото, либо удалить задачу-заглушку. (Удалена; мобильное приложение загружает фото через `/media/upload`.)
- [x] Не хранить локальные пути в `InspectionPhoto.file_url`.

---

## 15. Phase 9 — P1: фронтенд

### 9.1 TypeScript

- [x] Довести `npx tsc --noEmit` до нуля ошибок.
- [ ] Убрать неиспользуемые импорты и `any` в критичных местах. (Неиспользуемые убраны; часть `as any` осталась.)
- [x] Исправить типы `OrganizationsPage`, `SafetyRulesPage`, моков.
- [ ] Добавить `tsc --noEmit` в CI.

### 9.2 Сессия

Файл: `authStore.ts`.

- [x] При загрузке сначала пытаться refresh, а не удалять сессию по истёкшему access. (Сессия сохраняется при наличии refresh; обновление делает interceptor на первом 401.)
- [ ] Обновлять `user` после refresh.
- [ ] Обрабатывать `401` централизованно.
- [ ] Не хранить токены в `localStorage`, если можно использовать httpOnly-cookie; если оставляем, понимать риск XSS.

### 9.3 Профиль

- [x] Привести поля к backend: `full_name`, `email`, `manager_email`; либо добавить `phone`/`department` в модель и миграцию.
- [x] Не отправлять `phone`, если backend его игнорирует.
- [x] Показывать ошибки API.

### 9.4 Редактор чек-листа

- [x] Отправлять `type_code`, `is_active`, `version`. (`type_code` и `is_active` при обновлении; версия создаётся сервером.)
- [x] Не удалять пункты, использованные в инспекциях; работать с версиями. (Сервер создаёт новую версию.)
- [ ] Показывать, что редактирование создаёт новую версию.
- [ ] Запретить сохранение без нормативных ссылок, если это требование продукта.

### 9.5 Заполнение и завершение

- [x] `allChecklistsComplete` должен проверять все вопросы, а не `answers.length > 0`. (`answered_count`/`total_items` от backend)
- [x] Показывать количество неотвеченных.
- [x] Блокировать завершение при незаполненных обязательных полях.
- [x] Обрабатывать `409` при устаревшей инспекции.
- [x] Не разрешать ответы в `draft`, если backend это запрещает.

### 9.6 Дашборд и списки

- [ ] Использовать `/reports/dashboard/summary`, а не считать по первым 100. (дашборд уже на summary; проверить остальные списки)
- [ ] Добавить пагинацию/фильтры на сервере.
- [x] Убрать `console.log`. (убран в `ChecklistFiller`)
- [x] Скрывать административные действия по ролям. (навигация, организации; тест ролей)

### 9.7 Тесты

- [x] Vitest + Testing Library для authStore, ChecklistEditor, ChecklistFiller.
- [x] Тест на `/users/me`.
- [x] Тест на роли и скрытие кнопок.

---

## 16. Phase 10 — P1: медиа и файлы

Файл: `backend/src/api/v1/media.py`, `media_service.py`.

- [x] Разрешить только `image/jpeg`, `image/png`, `image/webp`; SVG либо запретить, либо отдавать как `attachment`.
- [x] Проверять магические байты, а не только `Content-Type`.
- [x] Ограничить размер на уровне приложения. (`MAX_PHOTO_SIZE_MB`, 10 МБ)
- [x] Добавить `X-Content-Type-Options: nosniff`. (+ `Content-Security-Policy: default-src 'none'; sandbox`)
- [x] Не хранить публичный URL; хранить object key, отдавать через proxy/presigned.
- [x] Сделать bucket приватным. (Публичная политика не выставляется; используется proxy `/media/{id}/content`.)
- [x] Добавить идемпотентность и лимит фото на ответ. (`checksum` + unique, `MAX_PHOTOS_PER_ANSWER`)
- [x] Удалять orphan-объекты. (При ошибке записи в БД и при удалении фото.)
- [x] Добавить тесты на SVG, большой файл, подмену MIME.

---

## 17. Phase 11 — P2: тесты, CI, репозиторий

### 11.1 Тесты backend

- [ ] Заполнить `conftest.py`: тестовая БД, транзакции, фикстуры пользователей/ролей/инспекций.
- [ ] Починить устаревшие smoke-тесты.
- [ ] Добавить тесты доступа, auth, миграций, чек-листов, завершения.
- [ ] Цель: хотя бы критические сценарии, не обязательно 100%.

### 11.2 Frontend/mobile тесты

- [x] Vitest для API-клиентов и ключевых компонентов. (11 тестов в `frontend-web/src/test/`)
- [x] Flutter widget/unit тесты для sync и локальной БД. (`offline_sync_test.dart`, `sync_service_test.dart`)
- [ ] `flutter analyze` в CI.

### 11.3 CI

- [ ] GitHub Actions: backend lint + pytest + alembic upgrade.
- [ ] Frontend: `npm ci`, `tsc --noEmit`, `npm run build`, тесты.
- [ ] Mobile: `flutter pub get`, `flutter analyze`, `flutter test`.
- [ ] Docker build из чистого clone.
- [ ] Секреты только через CI secrets.

### 11.4 Гигиена репозитория

- [ ] Удалить из индекса `.pyc`, `${APPDATA}/npm/node_modules`, `.gigacode`, логи, временные скрипты, дубли `openapi*.json`.
- [ ] Обновить `.gitignore`.
- [ ] Не хранить APK в git; собирать в CI или монтировать.
- [ ] Починить `frontend-web/Dockerfile`: `COPY public/*.apk` не должен ломать сборку без APK.
- [ ] Убрать временные root-скрипты или перенести в `tools/` с документацией.
- [ ] Проверить, что `git clone` + `docker compose build` работает без локальных файлов.

---

## 18. Phase 12 — P1: production-развёртывание

- [ ] Все секреты через env/secret manager; дефолтов нет.
- [ ] HTTPS обязателен; HTTP редиректит на HTTPS.
- [ ] HSTS, security headers, `nosniff`, CSP при возможности.
- [ ] CORS только конкретные origins.
- [ ] PostgreSQL/Redis/MinIO не доступны из интернета.
- [ ] Пароль Redis, приватный bucket MinIO.
- [ ] Бэкапы БД и проверка восстановления.
- [ ] Healthcheck и алерты.
- [ ] Лимиты ресурсов контейнеров.
- [ ] Логи структурированные, без токенов и персональных данных.
- [ ] Runbook: миграции, откат, восстановление.

---

## 19. Предлагаемая последовательность коммитов/PR

1. `chore: baseline and environment notes` — только документация/скрипты, без логики.
2. `fix(auth): token types, refresh blacklist, logout invalidation` + тесты.
3. `fix(routes): users/me route order` + тесты.
4. `feat(rbac): scoped access helpers and enforcement` + матрица тестов.
5. `fix(db): schema reconciliation migration and entrypoint` + проверка на пустой БД.
6. `feat(checklists): immutable versions and answer snapshots` + миграция/тесты.
7. `fix(inspections): validation, completion rules, unified score` + тесты.
8. `fix(mobile): offline cache, per-user storage, sync queue` + тесты.
9. `fix(workers): task registration, report generation` + тесты.
10. `fix(web): types, auth session, checklist editor, profile` + тесты.
11. `fix(media): upload validation and private storage` + тесты.
12. `chore(ci): lint, tests, docker build` + чистка репозитория.
13. `docs: align documentation with implementation`.

Каждый PR должен быть небольшим, с описанием риска и проверками. Не смешивать RBAC и редизайн UI в одном PR.

---

## 20. Открытые решения, которые нужно подтвердить у продукта

1. Кто имеет право создавать/редактировать шаблоны чек-листов: только admin или отдельная роль?
2. Должен ли scheduler видеть все инспекции организации или только агрегаты?
3. Может ли coordinator редактировать инспекцию после начала?
4. Считается ли `na/no_data` нарушением в отчётности?
5. Нужна ли электронная подпись инспектора и акта?
6. Нужны ли акты/докладные в DOCX/PDF в ближайшем релизе?
7. Какая политика хранения фото и персональных данных?
8. Нужно ли офлайн-создание инспекции или только заполнение существующей?
9. Должен ли logout завершать все сессии или только текущую?
10. Допустимо ли использовать httpOnly-cookie вместо localStorage для веба?

Ответы записать в ADR или в этот файл, чтобы новый чат не гадал.

---

## 21. Быстрый чек-лист приёмки P0

- [ ] `/api/v1/users/me` GET/PUT работает, есть тест.
- [ ] Inspector A не читает/не меняет инспекцию Inspector B.
- [ ] Inspector не может создать/удалить чек-лист.
- [ ] Coordinator не видит чужое предприятие.
- [ ] Refresh-токен нельзя использовать как access.
- [ ] Logout делает refresh недействительным.
- [ ] Смена пароля инвалидирует старые сессии.
- [ ] `alembic upgrade head` на пустой БД проходит.
- [ ] `docker compose up` поднимает приложение с миграциями.
- [ ] Редактирование шаблона не меняет завершённую инспекцию.
- [ ] Завершение без ответов/фото запрещено.
- [ ] Score одинаков на backend, web и mobile.
- [ ] Celery-задачи зарегистрированы.
- [ ] `npx tsc --noEmit` без ошибок.
- [ ] В репозитории нет действующих секретов.
- [ ] Чистый clone собирается Docker-ом.

---

## 22. Полезные ссылки внутри проекта

- `backend/src/api/deps.py` — текущие зависимости аутентификации.
- `backend/src/api/v1/users.py` — пользователи и проблемный `/me`.
- `backend/src/api/v1/inspections.py` — инспекции, ответы, предприятия.
- `backend/src/api/v1/checklists.py` — шаблоны и разрушающее обновление.
- `backend/src/services/auth_service.py` — логин, refresh, биометрия.
- `backend/src/workers/` — Celery и заглушки.
- `backend/migrations/` — Alembic и ручные SQL.
- `frontend-web/src/stores/authStore.ts` — сессия.
- `frontend-web/src/pages/ChecklistEditorPage.tsx` — редактор шаблона.
- `frontend-web/src/components/ChecklistFiller.tsx` — заполнение.
- `inspectra_mobile/lib/features/sync/sync_service.dart` — синхронизация.
- `inspectra_mobile/lib/data/local/app_database.dart` — локальная БД.
- `docker-compose.yml`, `DEPLOY.md` — инфраструктура.

---

## 23. Финальное правило для нового чата

Если возникает сомнение между «быстро починить симптом» и «сохранить целостность данных и доступ», выбирайте второе. Для системы производственной безопасности ошибка доступа или потеря истории инспекции хуже, чем временно неудобный UI.

Перед началом работы напишите в чат: «Прочитал REMEDIATION_PLAN.md, начинаю с Phase 0, baseline: …». Это поможет не потерять контекст и не пропустить обязательные проверки.
