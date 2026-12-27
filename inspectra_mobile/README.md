# Inspectra Mobile

Мобильное приложение инспектора на Flutter (офлайн-первый режим).

**Версия:** `3.3.0+16` (`pubspec.yaml`), платформа: Android (iOS-проект присутствует, биометрия на iOS не реализована).

## Возможности

- Авторизация, хранение JWT в secure storage, вход по биометрии (Android Keystore, ECDSA P-256).
- Bootstrap после входа: загрузка справочников, шаблонов чек-листов и доступных инспекций в локальную SQLite (Drift).
- Создание инспекции, заполнение чек-листов (Да/Нет/Н/П, комментарии, зависимости и автоответы), фото со штампом даты/времени и геометки.
- Офлайн-очередь синхронизации с повторами и backoff, delta-sync и tombstones, разрешение конфликтов.
- Автоопределение сервера: список разрешённых адресов, прозвон, сканирование подсети /24, индикатор доступности.
- Экран уведомлений и FCM push.

## Стек

Provider, Dio, Drift/SQLite, go_router, camera, geolocator, image, connectivity_plus, flutter_secure_storage, local_auth, firebase_messaging, package_info_plus.

## Структура

```
lib/
├── core/       # config, network, auth (биометрия), di, router, theme, notifications
├── data/       # models, remote API, repositories, local/Drift
├── features/   # splash, auth, home, inspections, checklists, photos, sync, notifications, profile
└── widgets/    # общие виджеты и фирменный стиль
```

Маршруты: `/splash`, `/bootstrap`, `/login`, `/home`, `/inspections`, `/inspections/new`, `/inspections/:id`, `/checklists/:inspectionId/:checklistId`, `/notifications`, `/profile`.

## Конфигурация сервера

Адрес API задан в `lib/core/config/app_config.dart` (`allowedServerUrls`: первым production `https://inspectra.tech/api/v1`, резервный `http://10.0.2.2:8000/api/v1` — хост Android-эмулятора). В приложении адрес не вводится вручную: выполняется прозвон разрешённых адресов и сканирование подсети по порту 8000 (`/health`). Для физического устройства по USB:

```bash
adb reverse tcp:8000 tcp:8000
```

## Сборка и проверки

```bash
flutter pub get
dart run build_runner build      # генерация Drift (app_database.g.dart)
flutter analyze --no-pub         # без --no-pub команда зависает
flutter test
flutter build apk --debug        # build/app/outputs/flutter-apk/app-debug.apk
```

Сборка APK с Firebase Cloud Messaging (значения — из `google-services.json` Android-приложения `com.inspectra.inspectra_mobile`):

```bash
flutter build apk --debug \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=...
```

Если `FIREBASE_*` не заданы, приложение запускается без push (сервис работает в выключенном режиме). На сервере должны быть настроены `FCM_PROJECT_ID` и `FCM_SERVICE_ACCOUNT_FILE`/`FCM_SERVICE_ACCOUNT_JSON` (см. `DEPLOY.md`).

Установка на устройство:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## Релизная сборка и подпись

Релизный APK подписывается ключом организации через `inspectra_mobile/android/key.properties`
(в git не хранится, см. `.gitignore`). Файл должен содержать:

```properties
storePassword=<пароль хранилища>
keyPassword=<пароль ключа>
keyAlias=inspectra
storeFile=../../secrets/inspectra-release.jks
```

Сборка:

```bash
flutter build apk --release \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=...
```

Готовый файл: `build/app/outputs/flutter-apk/app-release.apk`. Проверка подписи:
`apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk`.

## Правила работы

- Ответы и фото доступны только для инспекции в статусе `in_progress`; в `draft`/`completed` экран работает в режиме чтения (бэкенд также отклоняет сохранение с HTTP 409).
- Фото сразу сохраняются в локальную БД и загружаются через очередь синхронизации; локальные и серверные фото не дублируются в UI.
- Локальные данные разделены по пользователям (переключение/очистка при login/logout).
