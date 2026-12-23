import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Cute magnifier mascot: floats up and down and blinks.
class FindItMascot extends StatefulWidget {
  final double size;
  final bool animate;

  const FindItMascot({super.key, this.size = 84, this.animate = true});

  @override
  State<FindItMascot> createState() => _FindItMascotState();
}

class _FindItMascotState extends State<FindItMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.animate && !reduce) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        final dy = math.sin(t * 2 * math.pi) * widget.size * 0.09;
        final blink = (t > 0.90 && t < 0.95) ? 0.1 : 1.0;
        return Transform.translate(
          offset: Offset(0, dy),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(painter: _MascotPainter(blink)),
          ),
        );
      },
    );
  }
}

class _MascotPainter extends CustomPainter {
  final double blink;

  _MascotPainter(this.blink);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 84, size.height / 84);

    final navy = Paint()..color = AppColors.navy;

    // Handle
    canvas.drawLine(
      const Offset(60, 60),
      const Offset(76, 76),
      Paint()
        ..color = AppColors.navy
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // Face
    canvas.drawCircle(
      const Offset(38, 40),
      30,
      Paint()
        ..color = const Color(0x2214225A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(const Offset(38, 38), 30, Paint()..color = Colors.white);

    // Eyes
    for (final x in [29.0, 47.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, 36),
          width: 8,
          height: 10 * blink,
        ),
        navy,
      );
    }

    // Smile
    final smile = Path()
      ..moveTo(31, 49)
      ..quadraticBezierTo(38, 55, 45, 49);
    canvas.drawPath(
      smile,
      Paint()
        ..color = AppColors.navy
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Cheeks
    final cheek = Paint()..color = const Color(0xCCFF8FAE);
    canvas.drawCircle(const Offset(22, 46), 4, cheek);
    canvas.drawCircle(const Offset(54, 46), 4, cheek);
  }

  @override
  bool shouldRepaint(covariant _MascotPainter old) => old.blink != blink;
}