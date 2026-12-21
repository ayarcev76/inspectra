import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../widgets/brand_shield.dart';
import '../../widgets/server_status_indicator.dart';
import 'auth_provider.dart';

/// Экран первичной загрузки данных для автономной работы.
class BootstrapScreen extends StatelessWidget {
  const BootstrapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24,
                  24,
                  24,
                  24 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandShield(size: 68)),
                      const SizedBox(height: 16),
                      Text(
                        'Загрузка данных для работы офлайн…',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        auth.bootstrapStage ?? 'Подготовка…',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (auth.bootstrapError == null) ...[
                        LinearProgressIndicator(
                          value: auth.bootstrapProgress > 0
                              ? auth.bootstrapProgress
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${(auth.bootstrapProgress * 100).round()}%',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelMedium,
                        ),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.onErrorContainer,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  auth.bootstrapError!,
                                  style: TextStyle(
                                    color: theme.colorScheme.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: auth.bootstrapping
                              ? null
                              : () => auth.retryBootstrap(),
                          icon: auth.bootstrapping
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh),
                          label: const Text('Повторить'),
                        ),
                        if (auth.canContinueOffline) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: auth.bootstrapping
                                ? null
                                : () => auth.continueOffline(),
                            icon: const Icon(Icons.cloud_off_outlined),
                            label: const Text('Продолжить офлайн'),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: auth.bootstrapping
                              ? null
                              : () => auth.logout(),
                          child: const Text('Выйти'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(
              top: 12,
              right: 16,
              child: ServerStatusIndicator(),
            ),
          ],
        ),
      ),
    );
  }
}
