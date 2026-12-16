import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/connectivity_service.dart';

/// Баннер «Нет соединения», переиспользуется на экранах.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final offline = context.watch<ConnectivityService>().offline;
    if (!offline) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: const Color(0xFFFFF3CD),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: const Row(
        children: [
          Icon(Icons.cloud_off_outlined, size: 18, color: Color(0xFFB26A00)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Нет соединения — данные сохраняются локально и отправятся позже',
              style: TextStyle(color: Color(0xFF8A5A00), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}