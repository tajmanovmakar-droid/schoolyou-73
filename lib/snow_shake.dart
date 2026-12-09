import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

class ShakeSnowOverlay extends StatefulWidget {
  final bool enabled;
  const ShakeSnowOverlay({super.key, required this.enabled});

  @override
  State<ShakeSnowOverlay> createState() => _ShakeSnowOverlayState();
}

class _ShakeSnowOverlayState extends State<ShakeSnowOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  StreamSubscription<UserAccelerometerEvent>? _sub;
  final List<_Flake> _flakes = [];
  DateTime _lastShake = DateTime.fromMillisecondsSinceEpoch(0);
  bool _snowing = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 7))
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed && mounted) setState(() => _snowing = false);
      });
    _sub = userAccelerometerEventStream().listen((e) {
      if (!widget.enabled || !mounted) return;
      final g = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      if (g > 16.5 && DateTime.now().difference(_lastShake).inMilliseconds > 1200) {
        _lastShake = DateTime.now();
        _triggerSnow();
      }
    });
  }

  void _triggerSnow() {
    HapticFeedback.mediumImpact();
    final rnd = Random();
    _flakes.clear();
    for (int i = 0; i < 65; i++) {
      _flakes.add(_Flake(
        x: rnd.nextDouble(),
        y0: -rnd.nextDouble() * 0.4,
        speed: 0.65 + rnd.nextDouble() * 0.75,
        radius: 2.2 + rnd.nextDouble() * 3.8,
        drift: (rnd.nextDouble() - 0.5) * 0.14,
      ));
    }
    setState(() => _snowing = true);
    _ctrl.forward(from: 0.0);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || !_snowing) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => CustomPaint(
          size: MediaQuery.of(context).size,
          painter: _SnowPainter(
            t: _ctrl.value,
            flakes: _flakes,
            color: isDark ? Colors.white : Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _Flake {
  final double x, y0, speed, radius, drift;
  _Flake({required this.x, required this.y0, required this.speed, required this.radius, required this.drift});
}

class _SnowPainter extends CustomPainter {
  final double t;
  final List<_Flake> flakes;
  final Color color;
  _SnowPainter({required this.t, required this.flakes, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final fade = t > 0.75 ? (1.0 - (t - 0.75) / 0.25).clamp(0.0, 1.0) : 1.0;
    for (final f in flakes) {
      final y = (f.y0 + t * f.speed * 1.35) * size.height;
      final x = (f.x + sin(t * 6.28 + f.x * 10) * 0.03 + f.drift * t) * size.width;
      canvas.drawCircle(Offset(x, y), f.radius, Paint()..color = color.withOpacity(0.78 * fade));
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => old.t != t;
}
