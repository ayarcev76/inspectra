import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'server_status_indicator.dart';

/// Фирменная градиентная шапка экрана в стиле веб-интерфейса
/// (синий баннер с иконкой-плашкой, заголовком и подзаголовком).
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleLines,
    this.icon,
    this.child,
  });

  final String title;
  final String? subtitle;
  final List<String>? subtitleLines;
  final IconData? icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppTheme.bannerGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
          if (icon != null) const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.90),
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                ],
                if (subtitleLines != null && subtitleLines!.isNotEmpty) ...[
                  SizedBox(height: subtitle != null ? 6 : 4),
                  ...subtitleLines!.map(
                    (line) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        line,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
                if (child != null) ...[const SizedBox(height: 12), child!],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const ServerStatusIndicator(onDark: true),
        ],
      ),
    );
  }
}
