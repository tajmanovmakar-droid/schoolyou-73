import 'dart:math';
import 'package:flutter/material.dart';

class PixelWavyProgressBar extends StatefulWidget {
  final double progress;
  final Color color;
  final Color trackColor;
  const PixelWavyProgressBar({
    super.key,
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  State<PixelWavyProgressBar> createState() => _PixelWavyProgressBarState();
}

class _PixelWavyProgressBarState extends State<PixelWavyProgressBar> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => SizedBox(
        height: 12,
        width: double.infinity,
        child: CustomPaint(
          painter: _WavyPainter(
            progress: widget.progress.clamp(0.0, 1.0),
            phase: _ctrl.value * 2 * pi,
            color: widget.color,
            trackColor: widget.trackColor,
          ),
        ),
      ),
    );
  }
}

class _WavyPainter extends CustomPainter {
  final double progress;
  final double phase;
  final Color color;
  final Color trackColor;
  _WavyPainter({required this.progress, required this.phase, required this.color, required this.trackColor});

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final activeW = size.width * progress;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (activeW < size.width) {
      canvas.drawLine(Offset(activeW + 4, midY), Offset(size.width, midY), trackPaint);
    }

    if (activeW > 2) {
      final wavePaint = Paint()
        ..color = color
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      final path = Path();
      for (double x = 0; x <= activeW; x += 2) {
        final y = midY + sin((x * 0.28) - phase) * 3.0;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, wavePaint);
    }
  }

  @override
  bool shouldRepaint(_WavyPainter old) => old.phase != phase || old.progress != progress;
}
