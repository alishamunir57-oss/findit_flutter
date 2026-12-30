import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import '../widgets/animations.dart';
import '../widgets/mascot.dart';

/// Animated splash. Shown by AuthGate while the session / role loads.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FindItMascot(size: 150),
            const SizedBox(height: 24),
            FadeSlideIn(
              delay: const Duration(milliseconds: 200),
              child: Text(
                'FindIT',
                style: GoogleFonts.nunito(
                  fontSize: 46,
                  fontWeight: FontWeight.w800,
                  color: context.findItText,
                ),
              ),
            ),
            const SizedBox(height: 6),
            FadeSlideIn(
              delay: Duration(milliseconds: 500),
              child: Text(
                'Lost it? Found it? Let us connect.',
                style: TextStyle(
                  color: context.findItTextSoft,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 32),
            const _BouncingDots(),
          ],
        ),
      ),
    );
  }
}

class _BouncingDots extends StatefulWidget {
  const _BouncingDots();

  @override
  State<_BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<_BouncingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final p = ((_c.value - i * 0.15) % 1.0 + 1.0) % 1.0;
          final y = p < 0.5 ? -9 * math.sin(p * 2 * math.pi) : 0.0;
          return Transform.translate(
            offset: Offset(0, y),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: context.findItAccent,
                shape: BoxShape.circle,
              ),
            ),
          );
        }),
      ),
    );
  }
}