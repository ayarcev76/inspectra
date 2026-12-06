#!/usr/bin/env pwsh
# Rebase editor script - replaces todo with our squashed version
$todo = @'
pick 32e8f4a fix(mobile): заменить Inspectra на Инспектра в пользовательских текстах
fixup a156dc6 fix: закрыть критические баги и подключить реальный API
fixup 68ec0d4 chore: удалить APK из git (превышает 100MB лимит GitHub)
pick f9640f5 feat(1): Repository + Service layer + AuthService + Tests
fixup 1901b5f test: добавить unit-тесты для ChecklistService (17 тестов)
pick e087e53 feat(mobile): биометрическая авторизация (отпечаток/лицо) и экран приветствия
fixup 935d7b3 fix(mobile): убрать настройку сервера — URL захардкожен в коде
fixup 0c32b9e fix(mobile): убрать разделитель и биометрию с login screen; перенести биометрию на welcome screen
pick a61a511 feat(mobile): добавить индикатор доступности сервера на экран логина
fixup 6904475 fix(mobile): восстановить чтение URL из SharedPreferences
fixup 7c2e6a7 fix(mobile): добавить 192.168.0.112 в network_security_config для HTTP в локальной сети
pick 74669aa feat(frontend): развёртывание APK мобильного приложения через nginx; включить APK в Dockerfile
fixup 93c2dac feat: обновить страницу мобильного приложения на v2.0.6 и исправить Dockerfile
fixup 7569621 remove mobile app: delete inspectra_mobile and add to gitignore
pick 8e5ebed fix: критические исправления auth, UI improvements, documentation update
fixup a9ac9d5 fix(frontend): authStore — убрать TTL check, использовать refresh token
pick 4021fcd feat(frontend): добавить кнопку 'Создать чек-лист' на страницу чек-листов
fixup ad5f1d5 feat(checklist-types): редактируемые типы чек-листов через UI
fixup 75202f9 fix: полная переделка CRUD чек-листов, флагов и обновления
'@
Set-Content -Path $args[0] -Value $todo -Encoding UTF8
