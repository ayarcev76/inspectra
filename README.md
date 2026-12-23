# Inspectra

Система инспекций производственной безопасности: веб-интерфейс для планирования и контроля, мобильное приложение для инспекторов (офлайн-первый режим) и REST API.

**Обновлено:** 23.12.2026

## Состав репозитория

| Каталог | Что внутри |
|---|---|
| `backend/` | FastAPI + SQLAlchemy 2.0 (async) + Alembic + Celery, PostgreSQL 15, Redis, MinIO |
| `frontend-web/` | React 18 + TypeScript + Vite + MUI 5 + React Query + Zustand |
| `inspectra_mobile/` | Flutter-приложение инспектора (Drift/SQLite, офлайн-синхронизация, биометрия) |
| `brand/` | Логотип «Инспектра» (концепция «Призма»), бренд-листы и исходники |
| `backups/`, `data/` | Локальные резервные копии и данные MinIO (не коммитятся) |

## Роли

- **admin** — управление пользователями, организациями, подрядчиками, чек-листами и настройками.
- **inspector** — назначенные инспекции, заполнение чек-листов, фотофиксация (мобильное приложение и веб).
- **manager** — руководитель: видит инспекции в своей зоне ответственности, дашборд и отчёты.
- **contractor** — представитель подрядной организации, видит связанные инспекции.

Зона видимости задаётся `scope_level` (`admin` / `organization` / `enterprise` / `department`) в записи роли пользователя.

## Основные возможности

- Инспекции с жизненным циклом `draft → in_progress → completed → archived`, чек-листами по типам работ, фотофиксацией и оценкой.
- Шаблоны чек-листов с разделами, пунктами, нормативами, флагами и зависимостями пунктов (автоответы).
- Организации → предприятия → подразделения (дерево), подрядные организации.
- Заявки на регистрацию с одобрением администратором.
- Отчёты: отчёт о проведённой инспекции в PDF/DOCX, еженедельная презентация PPTX, месячные отчёты инспекторов, сводка дашборда.
- Уведомления: настройки событий, входящие (inbox), Web Push (VAPID) и мобильный push (FCM HTTP v1); e-mail через SMTP отключён по умолчанию.
- Мобильное приложение: офлайн-первый режим (bootstrap/delta-sync), биометрия (Android), автоопределение сервера, FCM.

## Быстрый старт (Docker)

Требуются Docker и Docker Compose. В корне должен быть `.env` (шаблон — `.env.example`).

```bash
docker compose up -d --build
docker compose ps
curl http://localhost:8000/health
```

- Веб-интерфейс: http://localhost (nginx на порту 80)
- API и Swagger: http://localhost:8000/docs
- MinIO Console: http://localhost:9001

Локальные учётные данные администратора: `admin@inspectra.ru` / `admin123`.

Dev-оверрайд `docker-compose.override.yml` монтирует исходники `backend/src`, `backend/migrations` и `frontend-web/src` и включает hot-reload. После изменения кода пересобирайте контейнеры:

```bash
docker compose up -d --build backend celery-worker celery-beat
docker compose up -d --build frontend
```

### Полезные команды

```bash
docker compose logs -f backend
docker compose exec backend bash
docker compose exec backend alembic upgrade head
docker compose down            # остановить
docker compose down -v         # остановить и удалить тома
```

## Проверки

```bash
# Backend (тесты используют отдельную БД inspectra_test)
cd backend
pytest

# Frontend
cd frontend-web
npm test
npm run build

# Mobile
cd inspectra_mobile
flutter analyze --no-pub
flutter test
flutter build apk --debug
```

## Документация

- [`USER_GUIDE.md`](USER_GUIDE.md) — руководство пользователя: роли, работа в веб-интерфейсе и мобильном приложении, FAQ.
- [`SYSTEM_OVERVIEW.md`](SYSTEM_OVERVIEW.md) — архитектура, API, модель данных, безопасность, бизнес-правила.
- [`DEPLOY.md`](DEPLOY.md) — развёртывание на VDS Ubuntu.
- [`GIGACODE.md`](GIGACODE.md) — контекст для разработчика/ИИ-ассистента: структура, команды, паттерны и подводные камни.
- [`frontend-web/README.md`](frontend-web/README.md) — веб-клиент.
- [`inspectra_mobile/README.md`](inspectra_mobile/README.md) — мобильное приложение.
- [`brand/README.md`](brand/README.md) — логотип и фирменный стиль.

Живая документация API доступна на `/docs` (Swagger UI) и `/redoc`.
