# ---- Stage 1: Build ----
FROM node:20-alpine AS build

WORKDIR /app

# Копируем только package.json для кэширования слоёв
COPY package.json package-lock.json* ./

# Устанавливаем зависимости
RUN npm ci --no-audit --no-fund 2>&1

# Копируем исходный код
COPY . .

# Собираем проект
RUN npm run build

# ---- Stage 2: Production ----
FROM nginx:alpine AS production

ENV BACKEND_HOST=backend

# Устанавливаем зависимости для nginx
RUN apk add --no-cache bash

# Копируем собранный фронтенд
COPY --from=build /app/dist /usr/share/nginx/html

# Копируем APK мобильного приложения (если есть)
COPY --chmod=644 public/*.apk /usr/share/nginx/html/ 2>/dev/null || true

# Копируем конфигурацию nginx
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Создаём директорию для PID и кэша
RUN mkdir -p /var/cache/nginx /var/log/nginx /run/nginx

# Копируем entrypoint для подстановки BACKEND_HOST
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD wget -qO- http://localhost:80/health || exit 1

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["nginx", "-g", "daemon off;"]
