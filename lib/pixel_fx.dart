import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

class PixelShapesWallpaper extends StatefulWidget {
  final bool enabled;
  const PixelShapesWallpaper({super.key, required this.enabled});

  @override
  State<PixelShapesWallpaper> createState() => _PixelShapesWallpaperState();
}

class _PixelShapesWallpaperState extends State<PixelShapesWallpaper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 26))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: RepaintBoundary(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => CustomPaint(
              size: MediaQuery.of(context).size,
              painter: _ShapesBgPainter(
                t: _ctrl.value,
                c1: cs.primaryContainer.withOpacity(0.55),
                c2: cs.tertiaryContainer.withOpacity(0.45),
                c3: cs.secondaryContainer.withOpacity(0.50),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShapesBgPainter extends CustomPainter {
  final double t;
  final Color c1, c2, c3;
  _ShapesBgPainter({required this.t, required this.c1, required this.c2, required this.c3});

  void _drawCookie(Canvas canvas, Offset center, double r, int petals, double depth, double rot, Color color) {
    final paint = Paint()..color = color;
    final path = Path();
    for (int i = 0; i <= 90; i++) {
      final a = (i / 90) * 2 * pi;
      final rad = r * (1.0 + depth * cos(petals * a));
      final x = center.dx + rad * cos(a + rot);
      final y = center.dy + rad * sin(a + rot);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ang = t * 2 * pi;
    _drawCookie(
      canvas,
      Offset(size.width * 0.22 + sin(ang) * 24, size.height * 0.20 + cos(ang) * 18),
      115,
      8,
      0.16,
      ang,
      c1,
    );
    _drawCookie(
      canvas,
      Offset(size.width * 0.80 + cos(ang) * 22, size.height * 0.48 + sin(ang) * 26),
      130,
      4,
      0.13,
      -ang * 0.8,
      c2,
    );
    _drawCookie(
      canvas,
      Offset(size.width * 0.30 + sin(ang * 0.7) * 20, size.height * 0.82 + cos(ang * 0.7) * 20),
      110,
      6,
      0.18,
      ang * 0.6,
      c3,
    );
  }

  @override
  bool shouldRepaint(_ShapesBgPainter old) => old.t != t;
}

class CelebrationBurst extends StatefulWidget {
  final int triggerTick;
  const CelebrationBurst({super.key, required this.triggerTick});

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<CelebrationBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final List<_Particle> _parts = [];
  int _last = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  }

  @override
  void didUpdateWidget(CelebrationBurst old) {
    super.didUpdateWidget(old);
    if (widget.triggerTick != _last) {
      _last = widget.triggerTick;
      final rnd = Random();
      _parts.clear();
      for (int i = 0; i < 42; i++) {
        _parts.add(_Particle(
          vx: (rnd.nextDouble() - 0.5) * 420,
          vy: -220 - rnd.nextDouble() * 340,
          size: 6 + rnd.nextDouble() * 6,
          colorIdx: i % 3,
          spin: (rnd.nextDouble() - 0.5) * 10,
        ));
      }
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = [cs.primary, cs.tertiary, cs.secondary];
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          if (!_ctrl.isAnimating) return const SizedBox.shrink();
          return CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _ConfettiPainter(t: _ctrl.value, parts: _parts, palette: palette),
          );
        },
      ),
    );
  }
}

class _Particle {
  final double vx, vy, size, spin;
  final int colorIdx;
  _Particle({required this.vx, required this.vy, required this.size, required this.colorIdx, required this.spin});
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<_Particle> parts;
  final List<Color> palette;
  _ConfettiPainter({required this.t, required this.parts, required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(size.width / 2, size.height * 0.45);
    for (final p in parts) {
      final x = start.dx + p.vx * t;
      final y = start.dy + p.vy * t + 480 * t * t;
      final paint = Paint()..color = palette[p.colorIdx].withOpacity((1.0 - t).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.65), const Radius.circular(3)), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
