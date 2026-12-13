# План разработки Inspectra v2.0

> Обновлено: 2026-12-06

## Текущее состояние

| Компонент | Готовность | Статус |
|-----------|-----------|--------|
| Backend API | ~85% | Ядро + settings + media + reports работают |
| Frontend (React) | ~90% | Все страницы подключены к API, ключевые баги исправлены |
| Mobile (Flutter) | ~70% | Офлайн-первый каркас: auth, создание инспекции, заполнение чек-листов, фото со штампом, sync-engine |
| Workers (Celery) | ~20% | report_gen работает, notification/photo_sync — stubs |
| Тесты | ~30% | smoke + security + auth service tests |
| DevOps | ~60% | Docker работает, VDS не выполнен |

---

## Этап 1: Стабильность и качество ✅ ЗАВЕРШЁН

### 1.1 Security hardening ✅
- ✅ Token blacklist теперь работает по JWT-токену (не по refresh_id)
- ✅ Refresh token rotation работает корректно
- ✅ Rate limiting на `/auth/login` (5 попыток/5 мин)
- ✅ Убраны дефолтные секреты из docker-compose

### 1.2 Backend fixes ✅
- ✅ Авто-commit в `get_db` обернут в try/except
- ✅ `asyncio.to_thread()` вместо `run_in_executor`
- ✅ Batch-load вместо N+1 в отчётах
- ✅ Один flush вместо множественных в цикле
- ✅ Scope logic вынесена в `_compute_scope()`
- ✅ `__import__('sqlalchemy')` заменён на proper imports

### 1.3 Frontend fixes ✅
- ✅ authStore — проверка TTL токена при загрузке
- ✅ PlansPage — useEffect вместо useState
- ✅ "Безопасность" → вкладка "Ключевые правила" в Чек-листах
- ✅ Дерево организаций — сворачиваемые узлы
- ✅ Логотип увеличен (2.0rem, 56×56)

### 1.4 Редактируемые типы чек-листов ✅
- ✅ Модель `ChecklistType` — таблица `checklist_types` в БД
- ✅ CRUD API: `GET/POST/PUT/DELETE /api/v1/checklist-types`
- ✅ Миграция `006` с seed-данными (8 типов)
- ✅ Страница CRUD в вкладке "Типы" на `/checklists`
- ✅ `ChecklistEditorPage` загружает типы из API (убран хардкод)

---

## Этап 2: Расширение функционала (3 недели)

### 2.1 Reports & Export
- [ ] Реальная генерация PPTX через `python-pptx` (report_gen worker)
- [ ] DOCX акт инспекции (docx library)
- [ ] Email-отчёты через SMTP (Celery worker)
- [ ] Endpoint `GET /inspections/{id}/answers` — детальные ответы
- [ ] Endpoint `GET /media/{photo_id}` — скачивание фото

### 2.2 Notification system
- [ ] Push-уведомления (FCM) для мобильного приложения
- [ ] Email-уведомления о новых инспекциях/назначениях
- [ ] Notification endpoint в API
- [ ] Badge с реальным счётчиком во frontend

### 2.3 Media / Photos
- [x] Прикрепление фото к пунктам чек-листа в веб-интерфейсе (upload/list/delete/preview)
- [x] Отдача фото через backend proxy (JWT-авторизация, без публичного MinIO)
- [x] Валидация обязательных фото по флагам `photo_required_yes` / `photo_required_no`
- [ ] Photo capture в мобильном приложении (camera package)
- [ ] Compression before upload
- [ ] GPS tagging для фото

### 2.4 Frontend polish
- [ ] InspectionDetailPage — реальные данные вместо mock
- [ ] Dark mode toggle (theme уже готов)
- [ ] uiStore persistence (sidebar state)
- [ ] `.env.example` для frontend

---

## Этап 3: Mobile App (3 недели)

### 3.1 Auth & Storage
- [x] Auth через Dio + flutter_secure_storage
- [x] JWT storage с TTL check (парсинг `exp` из токена)
- [ ] Биометрический вход (local_auth) — опционально

### 3.2 Core features
- [x] Inspection creation flow (каскад орг/предприятие/подразделение + работы)
- [x] Inspection detail screen (start/complete, score)
- [x] Checklist filling screen (Да/Нет/Н/П, флаги, комментарии, авто-сейв)
- [x] Photo capture + upload (camera/image_picker/geolocator + штамп + permission_handler)
- [ ] Registration screen
- [x] Platform selection (с фильтрацией по scope пользователя)

### 3.3 Offline & Sync
- [x] Offline answer caching (Drift/SQLite)
- [x] Sync queue (dirty-ответы + несинхронизированные фото, ретраи)
- [ ] Conflict resolution при sync
- [ ] Background sync (workmanager)

---

## Этап 4: Production Deployment (2 недели)

### 4.1 VDS Deployment
- [ ] Ubuntu 22.04 server setup
- [ ] Docker + Docker Compose installation
- [ ] Production secrets generation
- [ ] Domain + Let's Encrypt HTTPS
- [ ] UFW + fail2ban + SSH hardening

### 4.2 Monitoring & Backups
- [ ] Daily DB backups (cron, 7-day retention)
- [ ] Prometheus + Grafana monitoring
- [ ] Log rotation (json-file driver)
- [ ] Healthcheck alerts

### 4.3 CI/CD
- [ ] GitHub Actions pipeline
- [ ] Auto-build Docker images on push
- [ ] Lint + test on PR
- [ ] Auto-deploy to staging

---

## Приоритеты

| Приоритет | Задачи |
|-----------|--------|
| **P0** | Token blacklist → Redis, тесты для critical path |
| **P1** | Report generation (PPTX/DOCX), notification system |
| **P2** | Mobile auth, photo capture, offline sync |
| **P3** | Production deployment, CI/CD, monitoring |

## Метрики успеха

| Метрика | Текущее | Цель (Этап 1) | Цель (Этап 4) |
|---------|---------|---------------|---------------|
| Тестовое покрытие | ~30% | 60% | 80%+ |
| API endpoints | 40 | 45 | 50 |
| Workers | 2 working | 3 working | 5 working |
| Mobile features | 5% | 70% | 95% |
| Production readiness | 0% | 50% | 100% |
