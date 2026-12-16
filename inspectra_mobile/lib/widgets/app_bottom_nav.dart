import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/router/app_router.dart';

/// Нижняя навигация приложения: Главная и Инспекции.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current});

  /// Текущий раздел: `kHomePath` или `kInspectionsPath`.
  final String current;

  @override
  Widget build(BuildContext context) {
    final homeActive = current == kHomePath;
    return BottomNavigationBar(
      currentIndex: homeActive ? 0 : 1,
      onTap: (index) {
        context.go(index == 0 ? kHomePath : kInspectionsPath);
      },
      selectedItemColor: Theme.of(context).colorScheme.primary,
      unselectedItemColor: Colors.grey.shade500,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Главная',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.fact_check_outlined),
          activeIcon: Icon(Icons.fact_check),
          label: 'Инспекции',
        ),
      ],
    );
  }
}