# Inspectra — веб-интерфейс

SPA для управления инспекциями, чек-листами, организациями и отчётами.

## Стек

- React 18 + TypeScript
- Vite 5
- Material-UI 5
- React Router v6
- Zustand (auth, UI, toast)
- TanStack React Query v5
- react-hook-form + zod
- Vitest + Testing Library + jsdom

## Запуск

```bash
npm install
npm run dev
```

Откроется на `http://localhost:3000` (прокси `/api` → `http://localhost:8000`).

### Переменные окружения

Скопируйте `.env.example` в `.env` при необходимости. По умолчанию используется `VITE_API_BASE_URL=/api` — в Docker nginx проксирует `/api` на сервис `backend:8000`.

## Сборка

```bash
npm run build
npm test
```

## Docker

```bash
docker compose up -d --build frontend
```

Фронтенд раздаётся через Nginx на порту 80; вместе с ним публикуются APK из `public/*.apk` для страницы `/mobile-app`.

## Доступ

Локальный администратор: `admin@inspectra.ru` / `admin123`.

## Страницы

`/login`, `/register`, `/` (дашборд), `/inspections`, `/inspections/new`, `/inspections/:id`, `/inspections/:id/checklists/:checklistId`, `/inspections/:id/violations/:answerId`, `/checklists` (чек-листы, типы, ключевые правила), `/checklists/new`, `/checklists/:id`, `/checklists/:id/edit`, `/organizations`, `/contractors` (admin), `/users` (admin), `/settings` (admin), `/settings/notifications` (admin), `/notifications`, `/mobile-app`, `/profile`.

## Паттерны

- **routes.tsx** — обычные import страниц (НЕ `React.lazy`), `RouteGuard` для авторизации и ролей.
- **api/client.ts** — axios с автоматическим refresh при 401 и повтором запроса.
- **stores/authStore.ts** — Zustand без `persist`, синхронный localStorage, проверка TTL JWT при загрузке.
- **AppLayout** — меню скрывает «Организация» и «Чек-листы» для `inspector`/`contractor`; для `admin` добавляются разделы «Пользователи», «Подрядные организации», «Настройки».
