import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/di/app_services.dart';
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
              padding: const EdgeInsets.all(16),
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
                      ListTile(
                        leading: const Icon(Icons.sync),
                        title: const Text('Синхронизировать сейчас'),
                        subtitle: const Text(
                            'Отправить сохранённые офлайн ответы и фото'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _syncNow(context),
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
                        content: const Text('Завершить сессию?'),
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

  Future<void> _syncNow(BuildContext context) async {
    final services = context.read<AppServices>();
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Синхронизация…')),
    );
    // Ручной повтор ранее проваленных операций.
    final failedItems = await services.database.failedQueue();
    for (final item in failedItems) {
      await services.database.retryQueueItem(item.id);
    }
    final result = await services.syncService.runOnce();
    final parts = <String>[
      'Отправлено ответов: ${result.pushedAnswers}',
      'фото: ${result.uploadedPhotos}',
    ];
    if (result.failedAnswers > 0) {
      parts.add('ошибок: ${result.failedAnswers}');
    }
    if (result.conflictAnswers > 0) {
      parts.add('конфликтов: ${result.conflictAnswers}');
    }
    messenger.showSnackBar(
      SnackBar(content: Text(parts.join(', '))),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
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
