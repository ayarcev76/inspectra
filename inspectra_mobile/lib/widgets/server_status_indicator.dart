import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/connectivity_service.dart';

enum _ServerStatus { searching, online, offline }

/// Небольшой индикатор доступности сервера в виде лампочки:
/// зелёный — сервер доступен, красный — недоступен, жёлтый — идёт поиск.
class ServerStatusIndicator extends StatelessWidget {
  const ServerStatusIndicator({super.key, this.size = 12, this.onDark = false});

  /// Диаметр «лампочки».
  final double size;

  /// Используется поверх тёмной/цветной шапки.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final status = context.select<ConnectivityService, _ServerStatus>((c) {
      if (c.searching) return _ServerStatus.searching;
      return c.serverReachable ? _ServerStatus.online : _ServerStatus.offline;
    });

    final Color color;
    final String label;
    switch (status) {
      case _ServerStatus.searching:
        color = const Color(0xFFF59E0B);
        label = 'Поиск сервера…';
        break;
      case _ServerStatus.online:
        color = const Color(0xFF22C55E);
        label = 'Сервер доступен';
        break;
      case _ServerStatus.offline:
        color = const Color(0xFFEF4444);
        label = 'Сервер недоступен';
        break;
    }

    final ringColor = onDark
        ? Colors.white.withValues(alpha: 0.9)
        : Colors.black.withValues(alpha: 0.12);

    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.55),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
    );

    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        child: SizedBox(
          width: size + 10,
          height: size + 10,
          child: Center(child: dot),
        ),
      ),
    );
  }
}
