import 'dart:math';
import 'package:flutter/material.dart';

class ExpressiveMorphTimer extends StatelessWidget {
  final int seconds;
  final ColorScheme cs;
  const ExpressiveMorphTimer({super.key, required this.seconds, required this.cs});

  @override
  Widget build(BuildContext context) {
    final shapes = [
      (0, 0.0),
      (4, 0.16),
      (3, 0.14),
      (6, 0.14),
      (5, 0.15),
      (8, 0.11),
    ];
    final target = shapes[seconds % shapes.length];

    return TweenAnimationBuilder<double>(
      key: ValueKey(seconds),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 520),
      curve: Curves.elasticOut,
      builder: (context, t, _) {
        final prev = shapes[(seconds + 1) % shapes.length];
        final lobes = prev.$1 + (target.$1 - prev.$1) * t;
        final amp = prev.$2 + (target.$2 - prev.$2) * t;
        final angle = (60 - seconds) * (pi / 6) + (t * 0.25);

        return SizedBox(
          width: 54,
          height: 54,
          child: CustomPaint(
            painter: _ExpressiveShapePainter(
              color: cs.primary,
              lobes: lobes,
              amplitude: amp,
              rotation: angle,
            ),
            child: Center(
              child: Transform.scale(
                scale: 0.85 + 0.15 * t,
                child: Text(
                  '$seconds',
                  style: TextStyle(
                    color: cs.onPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ExpressiveShapePainter extends CustomPainter {
  final Color color;
  final double lobes;
  final double amplitude;
  final double rotation;

  _ExpressiveShapePainter({
    required this.color,
    required this.lobes,
    required this.amplitude,
    required this.rotation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);
    final baseR = (size.width / 2) * (1.0 - amplitude);
    final path = Path();

    const steps = 90;
    for (int i = 0; i <= steps; i++) {
      final theta = (i / steps) * 2 * pi;
      final wave = sin(lobes.round() * theta + rotation) * (baseR * amplitude);
      final r = baseR + wave;
      final x = center.dx + r * cos(theta);
      final y = center.dy + r * sin(theta);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ExpressiveShapePainter old) =>
      old.lobes != lobes || old.amplitude != amplitude || old.rotation != rotation || old.color != color;
}
