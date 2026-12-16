import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';

/// Чип статуса в фирменном стиле (цветной бейдж как в веб-интерфейсе).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final String status;

  static Color _color(String status) {
    switch (status) {
      case 'draft':
        return const Color(0xFF9E9E9E);
      case 'in_progress':
        return const Color(0xFFF9A825);
      case 'completed':
        return const Color(0xFF43A047);
      case 'submitted':
        return const Color(0xFF1976D2);
      case 'archived':
        return const Color(0xFF90A4AE);
      default:
        return const Color(0xFF9E9E9E);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        AppConstants.statusLabel(status),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}