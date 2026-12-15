import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/di/app_services.dart';
import '../../core/network/connectivity_service.dart';
import '../../data/local/app_database.dart';
import '../auth/auth_provider.dart';

/// Экран профиля: данные пользователя, уровень доступа, выход.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: user == null
          ? const Center(child: Text('Нет данных'))
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Text(
                      _initials(user.fullName),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    user.fullName,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(user.email,
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
                const SizedBox(height: 24),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.shield_outlined),
                        title: const Text('Уровень доступа'),
                        subtitle: Text(AppConstants.scopeLabel(user.scopeLevel)),
                      ),
                      ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: const Text('Роли'),
                        subtitle: Text(
                          user.roles.isEmpty ? '—' : user.roles.join(', '),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Card(child: _SyncStatusTile()),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      ValueListenableBuilder<String>(
                        valueListenable: AppConfig.baseUrl,
                        builder: (context, url, _) => ListTile(
                          leading: const Icon(Icons.dns_outlined),
                          title: const Text('Адрес сервера'),
                          subtitle: Text(url),
                          trailing: const Icon(Icons.edit_outlined),
                          onTap: () => _editServerUrl(context),
                        ),
                      ),
                      const _BiometricSettingTile(),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Выход'),
                        content: const Text(
                          'Завершить сессию? Локальные данные и фото будут удалены.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Отмена'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Выйти'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true && context.mounted) {
                      await context.read<AuthProvider>().logout();
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Выйти'),
                ),
              ],
            ),
    );
  }

  Future<void> _editServerUrl(BuildContext context) async {
    final services = context.read<AppServices>();
    final controller =
        TextEditingController(text: AppConfig.baseUrl.value);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Адрес сервера'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: const InputDecoration(
            hintText: 'http://192.168.0.10:8000/api/v1',
            helperText: 'Полный URL с префиксом /api/v1',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: const Text('По умолчанию'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) {
      // «По умолчанию»: сбрасываем к значению сборки.
      if (result != null) {
        await services.tokenStorage.clearApiBaseUrl();
        AppConfig.baseUrl.value = AppConfig.apiBaseUrl;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Адрес сервера сброшен')),
          );
        }
      }
      return;
    }
    var url = result;
    if (!url.startsWith('http')) url = 'http://$url';
    await services.tokenStorage.saveApiBaseUrl(url);
    AppConfig.baseUrl.value = url;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Адрес сервера сохранён')),
      );
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class _SyncStatusTile extends StatefulWidget {
  const _SyncStatusTile();

  @override
  State<_SyncStatusTile> createState() => _SyncStatusTileState();
}

class _SyncStatusTileState extends State<_SyncStatusTile> {
  SyncMetaData? _meta;
  bool _pending = false;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    AppServices.instance.syncService.addListener(_refresh);
    _refresh();
  }

  @override
  void dispose() {
    AppServices.instance.syncService.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _refresh() async {
    final db = AppServices.instance.database;
    final meta = await db.getSyncMeta();
    final pending = await db.hasPendingWork();
    if (!mounted) return;
    setState(() {
      _meta = meta;
      _pending = pending;
      _syncing = AppServices.instance.syncService.running;
    });
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final services = AppServices.instance;
    final offline = services.connectivity.offline;
    final result = await services.syncService.requestSync();
    final pending = await services.database.hasPendingSyncRequest();
    if (!mounted) return;
    await _refresh();
    if (!mounted) return;
    setState(() => _syncing = false);
    final lastError = services.syncService.lastError;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          offline || pending
              ? (lastError != null
                  ? 'Синхронизация отложена: $lastError'
                  : 'Сохранено локально. Синхронизация выполнится при появлении связи')
              : (result.hasWork
                  ? 'Синхронизация выполнена'
                  : 'Данные синхронизированы'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final offline = context.watch<ConnectivityService>().offline;
    final lastSync = _meta?.lastSyncAt;
    final subtitleParts = <String>[
      if (lastSync != null)
        'Последняя синхронизация: '
            '${DateFormat('dd.MM.yyyy HH:mm').format(lastSync.toLocal())}'
      else
        'Синхронизация ещё не выполнялась',
      if (_pending) 'Есть неотправленные изменения',
      if (offline) 'Нет соединения',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.sync),
          title: const Text('Синхронизация'),
          subtitle: Text(subtitleParts.join('\n')),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _syncing ? null : _syncNow,
              icon: _syncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync, size: 18),
              label: const Text('Синхронизировать'),
            ),
          ),
        ),
      ],
    );
  }
}

class _BiometricSettingTile extends StatefulWidget {
  const _BiometricSettingTile();

  @override
  State<_BiometricSettingTile> createState() => _BiometricSettingTileState();
}

class _BiometricSettingTileState extends State<_BiometricSettingTile> {
  bool? _supported;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_supported == null) {
      final auth = context.read<AuthProvider>();
      auth.isBiometricSupported().then((value) {
        if (mounted) setState(() => _supported = value);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (_supported != true) return const SizedBox.shrink();
    final enabled = auth.hasBiometricLogin;
    return SwitchListTile(
      secondary: const Icon(Icons.fingerprint),
      title: const Text('Вход по биометрии'),
      subtitle: Text(
        enabled
            ? 'Включён на этом устройстве'
            : 'Включите, чтобы входить без пароля',
      ),
      value: enabled,
      onChanged: auth.busy
          ? null
          : (value) async {
              final ok = value
                  ? await auth.enableBiometric()
                  : await auth.disableBiometric();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? (value
                            ? 'Биометрический вход включён'
                            : 'Биометрический вход отключён')
                        : (auth.error ?? 'Не удалось изменить настройку'),
                  ),
                ),
              );
            },
    );
  }
}
