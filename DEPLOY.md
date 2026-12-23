# Inspectra — развёртывание на VDS Ubuntu

**Обновлено:** 23.12.2026

Цель: развернуть Inspectra на сервере Ubuntu 22.04 LTS (2 CPU / 4 GB RAM / 40 GB SSD) через Docker Compose с HTTPS.

## 1. Подготовка сервера

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y git curl ufw fail2ban ca-certificates
```

## 2. Установка Docker и Docker Compose

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker
docker --version && docker compose version
```

## 3. Получение кода

```bash
sudo mkdir -p /opt/inspectra && sudo chown $USER:$USER /opt/inspectra
git clone <your-repo-url> /opt/inspectra
cd /opt/inspectra
```

## 4. Настройка `.env`

Скопируйте шаблон и заполните секреты:

```bash
cp .env.example .env
```

Обязательные переменные:

```env
POSTGRES_DB=inspectra
POSTGRES_USER=inspectra
POSTGRES_HOST=postgres
POSTGRES_PASSWORD=<сгенерировать>

MINIO_ROOT_USER=minio
MINIO_ROOT_PASSWORD=<сгенерировать>
MINIO_SECRET_KEY=<то же, что MINIO_ROOT_PASSWORD>

JWT_SECRET=<сгенерировать, минимум 32 символа>
JWT_ALGORITHM=HS256
JWT_ACCESS_TOKEN_MINUTES=15
JWT_REFRESH_TOKEN_DAYS=7

CORS_ORIGINS=https://inspectra.example.com
```

Генерация секретов:

```bash
openssl rand -hex 24   # POSTGRES_PASSWORD / MINIO_*
python3 -c "import secrets; print(secrets.token_urlsafe(48))"   # JWT_SECRET
```

Push-уведомления (опционально): `PUSH_NOTIFICATIONS_ENABLED=true`, `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `VAPID_SUBJECT`, `FCM_PROJECT_ID`, `FCM_SERVICE_ACCOUNT_FILE` / `FCM_SERVICE_ACCOUNT_JSON`. Для e-mail включите `NOTIFICATIONS_ENABLED=true` и настройте `SMTP_*` в `backend/.env` (или переменных сервиса backend).

### Мобильный push (Firebase Cloud Messaging)

1. В [Firebase Console](https://console.firebase.google.com/) создайте проект и добавьте Android-приложение с package name `com.inspectra.inspectra_mobile`.
2. В настройках проекта → **Service accounts** → **Generate new private key** скачайте JSON сервисного аккаунта и положите его в `secrets/firebase-service-account.json` (папка `secrets/` игнорируется git и монтируется в контейнеры как `/app/secrets`).
3. В `.env` укажите:

```env
FCM_PROJECT_ID=<project_id из JSON>
FCM_SERVICE_ACCOUNT_FILE=/app/secrets/firebase-service-account.json
```

4. Пересоздайте сервисы: `docker compose up -d --force-recreate backend celery-worker celery-beat`. Проверка: `GET /api/v1/push/status` должен вернуть `"fcm_configured": true`.
5. Для сборки APK возьмите параметры Android-приложения из `google-services.json` (Project settings → Your apps) и передайте через `--dart-define`: `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`.

> В production не используйте `docker-compose.override.yml` (dev-оверрайд с hot-reload).

## 5. Запуск

```bash
docker compose up -d --build
docker compose ps
curl http://localhost:8000/health
```

Миграции Alembic применяются автоматически при старте `backend` (`docker-entrypoint.sh`).

Создание администратора (если БД пустая):

```bash
docker compose exec backend python create_initial_admin.py
```

Локальные учётные данные по умолчанию: `admin@inspectra.ru` / `admin123` — **обязательно смените пароль** после первого входа.

## 6. Домен и HTTPS (Let's Encrypt)

1. Направьте A-запись домена на IP сервера.
2. Установите certbot и получите сертификат (веб-сервер на порту 80 должен быть доступен):

```bash
sudo apt install -y certbot
sudo certbot certonly --standalone -d inspectra.example.com
```

3. Обновите `frontend-web/nginx.conf`: `server_name inspectra.example.com;`, добавьте SSL-конфигурацию (443, сертификаты `/etc/letsencrypt/live/inspectra.example.com/`), проксирование `/api` на `backend:8000` и редирект 80 → 443.
4. Смонтируйте `/etc/letsencrypt` в контейнер `frontend` и пробросьте порт 443 в `docker-compose.yml`, затем пересоберите:

```bash
docker compose up -d --build frontend
```

5. Автопродление:

```bash
sudo crontab -e
# 0 3 * * * certbot renew --quiet --deploy-hook "docker compose -f /opt/inspectra/docker-compose.yml restart frontend"
```

## 7. Безопасность сервера

```bash
sudo ufw allow 22
sudo ufw allow 80
sudo ufw allow 443
sudo ufw enable
sudo systemctl enable --now fail2ban
```

В `/etc/ssh/sshd_config`: `PermitRootLogin no`, вход по ключу; перезапустить `ssh`.

## 8. Бэкапы PostgreSQL

Скрипт `/opt/inspectra/backup-db.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail
cd /opt/inspectra
mkdir -p backups
docker compose exec -T postgres pg_dump -U inspectra inspectra > "backups/inspectra-$(date +%F).sql"
find backups -name 'inspectra-*.sql' -mtime +7 -delete
```

```bash
chmod +x backup-db.sh
crontab -e
# 0 2 * * * /opt/inspectra/backup-db.sh
```

## 9. Мониторинг (опционально)

- Логи: `docker compose logs -f --tail=200 backend`, ротация через `logging` driver (`json-file`, `max-size`, `max-file`) в `docker-compose.yml`.
- Healthcheck backend — `GET /health` (уже в Dockerfile).
- По желанию добавить Prometheus + Grafana отдельными сервисами.

## 10. Обновление

```bash
cd /opt/inspectra
git pull
docker compose up -d --build
docker compose ps && curl http://localhost:8000/health
```

Мобильное приложение: APK для страницы `/mobile-app` кладётся в `frontend-web/public/` (файлы `*.apk`) и попадает в образ при сборке `frontend`.
