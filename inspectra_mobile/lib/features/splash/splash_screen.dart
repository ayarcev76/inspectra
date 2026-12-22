import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../widgets/brand_shield.dart';
import '../../widgets/server_status_indicator.dart';

/// Длительность анимации заставки (используется и роутером для её показа).
const Duration kSplashAnimationDuration = Duration(milliseconds: 4000);

/// Фирменная стартовая заставка: логотип появляется и плавно «устанавливается»,
/// пока загружаются и восстанавливаются данные приложения.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _fadeIn;
  late final Animation<double> _textSlide;
  String? _appVersion;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
    _controller = AnimationController(
      vsync: this,
      // Полный проигрыш: логотип вырастает, затем «приземляется».
      duration: kSplashAnimationDuration,
    );
    // Появление+увеличение логотипа с лёгкой «пружиной».
    _logoScale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
    );
    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 0.6, curve: Curves.easeOut),
    );
    // Текст и индикатор подъезжают снизу после появления логотипа.
    _textSlide = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 0.85, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _appVersion = info.version);
    } catch (_) {
      // Версия недоступна — заставка работает без неё.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0F172A) : Colors.white,
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              // Пульсация после приземления (для живости до конца загрузки).
              final idle =
                  (1 - (_controller.value - 0.8).clamp(0.0, 0.2) / 0.2);
              final pulse = 1.0 + 0.03 * (1 - idle);
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: _fadeIn.value,
                      child: Transform.scale(
                        scale: _logoScale.value * pulse,
                        child: const BrandShield(size: 84),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Opacity(
                      opacity: _textSlide.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, 24 * (1 - _textSlide.value)),
                        child: Column(
                          children: [
                            Text(
                              'Инспектра',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: dark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Система инспекций производственной безопасности',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: dark
                                    ? Colors.white70
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            if (_appVersion != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Версия $_appVersion',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: dark
                                      ? Colors.white54
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                            const SizedBox(height: 30),
                            const SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(strokeWidth: 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const Positioned(
            top: 12,
            right: 16,
            child: SafeArea(child: ServerStatusIndicator()),
          ),
        ],
      ),
    );
  }
}
