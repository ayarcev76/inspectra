# ============================================================
# Inspectra — Деплой на VDS Ubuntu
# ============================================================
# 
# ПЛАН:
# 1. Подготовка сервера (Ubuntu 22.04 LTS)
# 2. Установка Docker + Docker Compose
# 3. Настройка безопасности
# 4. Настройка домена и HTTPS (Let's Encrypt)
# 5. Деплой приложения
# 6. Мониторинг и бэкапы
# ============================================================

# ------------------------------------------------------------
# ЭТАП 1: Подготовка сервера
# ------------------------------------------------------------

# Обновить систему
sudo apt update && sudo apt upgrade -y

# Установить базовые утилиты
sudo apt install -y curl git vim

# ------------------------------------------------------------
# ЭТАП 2: Установка Docker + Docker Compose
# ------------------------------------------------------------

# Добавить репозиторий Docker
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Установить Docker
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Добавить текущего пользователя в группу docker (без sudo)
sudo usermod -aG docker $USER
# Выйти и войти снова, или: newgrp docker

# ------------------------------------------------------------
# ЭТАП 3: Подготовка окружения
# ------------------------------------------------------------

# Создать директорию для проекта
sudo mkdir -p /opt/inspectra
cd /opt/inspectra

# Создать .env файл с production-параметрами
sudo tee .env << 'EOF'
# База данных
POSTGRES_DB=inspectra
POSTGRES_USER=inspectra_prod
POSTGRES_PASSWORD=СЛЮЧАЙНЫЙ_ПАРОЛЬ_32_СИМВОЛА
POSTGRES_HOST=localhost
POSTGRES_PORT=5432
DATABASE_URL=postgresql+asyncpg://inspectra_prod:СЛЮЧАЙНЫЙ_ПАРОЛЬ_32_СИМВОЛА@postgres:5432/inspectra

# Redis
REDIS_URL=redis://redis:6379/0

# MinIO (S3 хранилище для фото)
MINIO_ENDPOINT=minio:9000
MINIO_ACCESS_KEY=minio_prod
MINIO_SECRET_KEY=ЕЩЁ_СЛЮЧАЙНЫЙ_ПАРОЛЬ_32_СИМВОЛА

# JWT
JWT_SECRET=СЮДА_ГЕНЕРАТОМ_ГЕНЕРИРУЕМ_256_БИТ_КЛЮЧ
JWT_ALGORITHM=HS256

# CORS — укажи свой домен
CORS_ORIGINS=https://inspectra.example.com,https://www.inspectra.example.com

# Port
API_PORT=8000
DEBUG=false
EOF

# Сгенерировать безопасные пароли:
#   openssl rand -hex 16         # для POSTGRES_PASSWORD и MINIO_SECRET_KEY
#   openssl rand -hex 32         # для JWT_SECRET

# ------------------------------------------------------------
# ЭТАП 4: Деплой приложения
# ------------------------------------------------------------

# Загрузить код на сервер (git clone или scp)
# git clone <your-repo-url> .
# или
# scp -r ./* user@your-server:/opt/inspectra/

# Проверить Dockerfile'ы и docker-compose.yml

# Собрать и запустить
sudo docker compose build
sudo docker compose up -d

# Проверить статус
sudo docker compose ps

# Посмотреть логи бэкенда
sudo docker compose logs -f backend

# Создать админа (запустить на бэкенде)
sudo docker compose exec backend python setup_test_admin.py

# ------------------------------------------------------------
# ЭТАП 5: Настройка домена и HTTPS (Let's Encrypt)
# ------------------------------------------------------------

# Если есть домен (например, inspectra.example.com):

# 1. Настроить A-запись домена на IP сервера
# 2. Установить Certbot
sudo apt install -y certbot python3-certbot-nginx

# 3. Получить SSL-сертификат (создаём временный nginx.conf)
sudo tee /etc/nginx/sites-available/inspectra << 'EOF'
server {
    listen 80;
    server_name inspectra.example.com;

    location / {
        return 301 https://$host$request_uri;
    }

    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }
}
EOF

sudo ln -s /etc/nginx/sites-available/inspectra /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx

# Генерация сертификата
sudo certbot certonly --standalone -d inspectra.example.com

# 4. Обновить nginx.conf для HTTPS
#    В frontend-web/nginx.conf заменить 80 на 443 ssl
#    Добавить SSL конфиг

# 5. Настроить автоматическое обновление сертификатов
sudo crontab -e
# Добавить:
# 0 3 * * * certbot renew --quiet && docker compose restart nginx

# ------------------------------------------------------------
# ЭТАП 6: Обновить frontend-web/nginx.conf для production
# ------------------------------------------------------------

# В frontend-web/nginx.conf заменить:
#   server_name localhost; → server_name inspectra.example.com;
#   добавить SSL конфиг после получения сертификата

# ------------------------------------------------------------
# ЭТАП 7: Безопасность (дополнительно)
# ------------------------------------------------------------

# firewall (ufw)
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 443/tcp   # HTTPS
sudo ufw enable

# Отключить root SSH-логин
sudo sed -i 's/^PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sudo systemctl reload sshd

# Создать пользователя без sudo (опционально)
sudo adduser deployer
sudo usermod -aG sudo deployer

# ------------------------------------------------------------
# ЭТАП 8: Бэкапы
# ------------------------------------------------------------

# Бэкап PostgreSQL
sudo tee /opt/inspectra/backup-db.sh << 'EOF'
#!/bin/bash
BACKUP_DIR=/opt/inspectra/backups
mkdir -p $BACKUP_DIR
DATE=$(date +%Y%m%d_%H%M%S)
docker compose exec -T postgres pg_dump -U inspectra_prod inspectra | gzip > $BACKUP_DIR/db_$DATE.sql.gz
# Хранить последние 7 дней
find $BACKUP_DIR -name "db_*.sql.gz" -mtime +7 -delete
EOF

sudo chmod +x /opt/inspectra/backup-db.sh

# Добавить в cron (ежедневный бэкап в 2:00)
echo "0 2 * * * /opt/inspectra/backup-db.sh" | sudo tee /etc/cron.d/inspectra-backup

# ------------------------------------------------------------
# ЭТАП 9: Мониторинг (опционально, Prometheus + Grafana)
# ------------------------------------------------------------

# Добавить в docker-compose.yml:
#   prometheus:
#     image: prom/prometheus
#     volumes:
#       - ./prometheus.yml:/etc/prometheus/prometheus.yml
#       - prometheus_data:/prometheus
#     ports:
#       - "9090:9090"

#   grafana:
#     image: grafana/grafana
#     ports:
#       - "3000:3000"

# ------------------------------------------------------------
# ИТОГОВАЯ СТРУКТУРА НА СЕРВЕРЕ
# ------------------------------------------------------------

# /opt/inspectra/
# ├── docker-compose.yml
# ├── .env                      # production секреты
# ├── backend/
# │   ├── Dockerfile
# │   ├── requirements.txt
# │   ├── src/
# │   ├── migrations/
# │   └── setup_test_admin.py
# ├── frontend-web/
# │   ├── Dockerfile
# │   ├── nginx.conf
# │   ├── docker-entrypoint.sh
# │   └── src/
# ├── inspectra_mobile/         # Flutter (пустой проект)
# ├── backups/                  # бэкапы БД
# └── backup-db.sh
