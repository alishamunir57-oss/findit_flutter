import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../theme/app_theme.dart';

/// Bell that swings when there are unread notifications and shows a badge.
class NotificationBell extends StatefulWidget {
  final Future<void> Function() onPressed;

  const NotificationBell({super.key, required this.onPressed});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();
  Timer? _timer;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _load());
  }

  Future<void> _load() async {
    try {
      final n = await NotificationService.getUnreadCount();
      if (mounted && n != _count) setState(() => _count = n);
    } catch (_) {
      // Ignore: bell simply shows no badge.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  double _angle(double t) {
    if (_count == 0 || t < 0.7 || t > 0.9) return 0;
    final k = (t - 0.7) / 0.2;
    return math.sin(k * math.pi * 5) * 0.3 * (1 - k);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () async {
        await widget.onPressed();
        _load();
      },
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, child) => Transform.rotate(
              angle: reduce ? 0 : _angle(_c.value),
              alignment: Alignment.topCenter,
              child: child,
            ),
            child: const Icon(Icons.notifications_outlined),
          ),
          if (_count > 0)
            Positioned(
              right: -5,
              top: -4,
              child: TweenAnimationBuilder<double>(
                key: ValueKey(_count),
                tween: Tween(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 500),
                curve: Curves.elasticOut,
                builder: (_, s, child) =>
                    Transform.scale(scale: s, child: child),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.coral,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _count > 99 ? '99+' : '$_count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}