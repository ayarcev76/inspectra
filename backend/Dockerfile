# ---- Stage 1: Build dependencies ----
FROM python:3.11-slim AS builder

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# ---- Stage 2: Production ----
FROM python:3.11-slim AS production

WORKDIR /app

# Создаём пользователя для запуска приложения и домашний каталог
# (нужен fontconfig/WeasyPrint для кэша шрифтов)
RUN groupadd -r appuser && useradd -r -g appuser -d /home/appuser -m appuser
ENV HOME=/home/appuser

# Устанавливаем postgresql-client для migrations, библиотеки Pango для WeasyPrint
# и шрифты с поддержкой кириллицы
RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql-client \
    libpango-1.0-0 \
    libpangoft2-1.0-0 \
    libharfbuzz0b \
    libfontconfig1 \
    fontconfig \
    fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*

# Копируем установленные пакеты из builder
COPY --from=builder /install /usr/local

# Копируем исходный код
COPY ./src ./src
COPY ./migrations ./migrations
COPY ./alembic.ini .
COPY ./migration_00*.sql ./migrations/

# Устанавливаем gunicorn для production
RUN pip install --no-cache-dir gunicorn uvicorn[standard]

# Настраиваем права
RUN chown -R appuser:appuser /app

USER appuser

# Порт API
EXPOSE 8000

# Healthcheck
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')" || exit 1

# Запуск с entrypoint для миграций
COPY --chmod=755 docker-entrypoint.sh /docker-entrypoint.sh

ENTRYPOINT ["/docker-entrypoint.sh"]

CMD ["uvicorn", \
     "src.main:app", \
     "--host", "0.0.0.0", \
     "--port", "8000", \
     "--log-level", "info"]
