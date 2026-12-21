import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/connectivity_service.dart';

/// Глобальный баннер с прогресс-баром «Ищу сервер…», показываемый во время
/// сканирования подсети устройства.
class ServerScanBanner extends StatelessWidget {
  const ServerScanBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<ConnectivityService, ({bool searching, double progress})>(
      selector: (_, connectivity) => (
        searching: connectivity.searching,
        progress: connectivity.scanProgress,
      ),
      builder: (context, state, _) {
        if (!state.searching) return const SizedBox.shrink();
        final theme = Theme.of(context);
        return SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(12),
              color: theme.colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Ищу сервер…',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        minHeight: 5,
                        value: state.progress > 0 ? state.progress : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
