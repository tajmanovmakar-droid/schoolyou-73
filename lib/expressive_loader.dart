import 'dart:math';
import 'package:flutter/material.dart';

class ExpressiveLoadingIndicator extends StatefulWidget {
  final double size;
  final String? label;
  const ExpressiveLoadingIndicator({super.key, this.size = 64, this.label});

  @override
  State<ExpressiveLoadingIndicator> createState() => _ExpressiveLoadingIndicatorState();
}

class _ExpressiveLoadingIndicatorState extends State<ExpressiveLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: cs.secondaryContainer,
            shape: BoxShape.circle,
          ),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => CustomPaint(
              painter: _M3ExpressiveShapePainter(
                t: _ctrl.value,
                color: cs.onSecondaryContainer,
              ),
            ),
          ),
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 12),
          Text(
            widget.label!,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _M3ExpressiveShapePainter extends CustomPainter {
  final double t;
  final Color color;
  _M3ExpressiveShapePainter({required this.t, required this.color});

  double _shapeRadius(int idx, double a) {
    switch (idx % 4) {
      case 0: // 8-лепестковый цветок
        return 0.56 + 0.14 * cos(8 * a);
      case 1: // Скруглённый 4-угольник (Squircle)
        return 0.60 + 0.09 * cos(4 * a);
      case 2: // 6-лучевая звезда-цветок
        return 0.55 + 0.16 * cos(6 * a);
      default: // Мягкий 3-листник
        return 0.57 + 0.13 * cos(3 * a);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.44;
    final scaled = t * 4.0;
    final idx = scaled.floor();
    final local = scaled - idx;
    final blend = Curves.easeInOutCubic.transform(local);
    final rot = t * 2 * pi;

    final path = Path();
    const steps = 140;
    for (int i = 0; i <= steps; i++) {
      final a = (i / steps) * 2 * pi;
      final r1 = _shapeRadius(idx, a);
      final r2 = _shapeRadius(idx + 1, a);
      final r = (r1 + (r2 - r1) * blend) * maxR;
      final x = center.dx + r * cos(a + rot);
      final y = center.dy + r * sin(a + rot);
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
  bool shouldRepaint(_M3ExpressiveShapePainter old) => old.t != t;
}
