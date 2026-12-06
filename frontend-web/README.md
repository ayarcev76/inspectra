# Inspectra — Frontend

Система инспекций производственной безопасности.

## Технологии

- React 18 + TypeScript
- Vite 5
- Material-UI 5
- React Router v6
- Zustand (state management)
- React Query v5
- react-hook-form + zod

## Установка

```bash
npm install
```

## Запуск

```bash
npm run dev
```

Откроется на `http://localhost:3000`.

## Сборка

```bash
npm run build
```

## Docker

```bash
docker compose up -d --build frontend
```

Фронтенд раздается через Nginx на порту 80.

## Демо-доступ

Email: `admin@inspectra.ru`
Пароль: `password`

## Известные паттерны

- **authStore** — без `persist` middleware. Синхронное localStorage. Проверка TTL токена при загрузке.
- **routes.tsx** — обычные import (НЕ React.lazy). RouteGuard для auth/role.
- **api/client.ts** — axios с refresh token retry (401 → auto refresh → retry).
- **PlansPage** — использует `useEffect` для загрузки данных.
