# Inspectra — Frontend

Система инспекций производственной безопасности.

## Технологии

- React 18 + TypeScript
- Vite 5
- Material-UI 5
- React Router v6
- Zustand (state management)
- React Query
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
docker build -t inspectra-frontend .
docker run -d --name inspectra-frontend -p 3000:80 inspectra-frontend
```

## Демо-доступ

Email: `admin@inspectra.ru`
Пароль: `password`
