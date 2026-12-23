import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Sky gradient with two slowly drifting clouds. Wrap the whole app with it.
class SkyBackground extends StatefulWidget {
  final Widget child;

  const SkyBackground({super.key, required this.child});

  @override
  State<SkyBackground> createState() => _SkyBackgroundState();
}

class _SkyBackgroundState extends State<SkyBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _cloud(double width) {
    return Container(
      width: width,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(40),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.skyTop,
                AppColors.skyMid,
                AppColors.skyBottom,
              ],
              stops: [0, 0.5, 1],
            ),
          ),
        ),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = Curves.easeInOut.transform(_c.value);
              return Stack(
                children: [
                  Positioned(top: 150, left: -20 + 70 * t, child: _cloud(120)),
                  Positioned(
                    top: 320,
                    right: -20 + 70 * (1 - t),
                    child: _cloud(90),
                  ),
                ],
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}