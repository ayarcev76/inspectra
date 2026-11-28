# План разработки Inspectra v2.0

> Обновлено: 2026-11-28

## Текущее состояние

| Компонент | Готовность | Статус |
|-----------|-----------|--------|
| Backend API | ~75% | Ядро + settings + media работают |
| Frontend (React) | ~85% | Все страницы подключены к API |
| Mobile (Flutter) | ~35% | UI есть, submit/storage сломаны |
| Workers (Celery) | ~20% | Все задачи — stubs |
| Тесты | ~15% | ~39 smoke-тестов |
| DevOps | ~60% | Docker работает, VDS не выполнен |

---

## Этап 1: Стабильность и качество (2 недели)

### 1.1 Service layer (Backend)
- [ ] Извлечь бизнес-логику из API роутов в `services/`
- [ ] Подключить `AuthService`, `ChecklistService`, `InspectionService`
- [ ] Создать `UserService` для self-update endpoints
- [ ] Убрать дублирование кода (login, CRUD)

### 1.2 Repository layer (Backend)
- [ ] Заполнить `repositories/` — базовые CRUD операции
- [ ] Вынести DB-запросы из роутов в репозитории
- [ ] Добавить pagination, filtering, ordering в base repo

### 1.3 Тесты
- [ ] Написать unit-тесты для сервисов (AuthService, ChecklistService)
- [ ] Integration-тесты для ключевых эндпоинтов (auth, inspections)
- [ ] Test DB isolation — отдельная база для тестов
- [ ] Целевое покрытие: 60%+

### 1.4 Security hardening
- [ ] Token blacklist → Redis (сейчас in-memory)
- [ ] Rate limiting на `/auth/login` и `/registration`
- [ ] Добавить `python-pptx` в requirements
- [ ] Убрать дефолтные секреты из docker-compose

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
- [ ] Photo capture в мобильном приложении (camera package)
- [ ] Compression before upload
- [ ] GPS tagging для фото
- [ ] Photo download в frontend (presigned URL)

### 2.4 Frontend polish
- [ ] InspectionDetailPage — реальные данные вместо mock
- [ ] Dark mode toggle (theme уже готов)
- [ ] uiStore persistence (sidebar state)
- [ ] Убрать dead code (RequestsPage.tsx)
- [ ] `.env.example` для frontend

---

## Этап 3: Mobile App (3 недели)

### 3.1 Storage & Auth fix
- [ ] Заменить custom storage на `shared_preferences`
- [ ] Добавить `path_provider` dependency
- [ ] Fix `getAnswer()` — return null вместо default pass
- [ ] Wire up `startInspection()` before checklist screen
- [ ] Null-safety в `DateTime.parse()` моделях

### 3.2 Core features
- [ ] Inspection creation flow (FAB dialog)
- [ ] Inspection detail screen
- [ ] Photo capture + upload (camera + permission_handler)
- [ ] Registration screen
- [ ] Platform selection

### 3.3 Offline & Sync
- [ ] Offline answer caching (hive/sqflite)
- [ ] Sync queue с exponential backoff
- [ ] Conflict resolution при sync
- [ ] Background sync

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
| **P0** | Token blacklist → Redis, rate limiting, тесты для critical path |
| **P1** | Service layer extraction, report generation, notification system |
| **P2** | Mobile storage fix, photo capture, offline sync |
| **P3** | Production deployment, CI/CD, monitoring |

## Метрики успеха

| Метрика | Текущее | Цель (Этап 1) | Цель (Этап 4) |
|---------|---------|---------------|---------------|
| Тестовое покрытие | ~15% | 60% | 80%+ |
| API endpoints | 30 | 40 | 45 |
| Workers | 0 working | 3 working | 5 working |
| Mobile features | 35% | 70% | 95% |
| Production readiness | 0% | 50% | 100% |
