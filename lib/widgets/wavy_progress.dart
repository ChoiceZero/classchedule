import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Material 3 Expressive wavy progress. The wave flattens as [progress]
/// approaches 1, so completion reads as calm and done.
class WavyProgress extends StatelessWidget {
  const WavyProgress({
    super.key,
    required this.progress,
    required this.color,
    required this.trackColor,
    this.height = 22,
    this.semanticLabel,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: semanticLabel,
      value: '${(target * 100).round()}%',
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: target),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => CustomPaint(
              painter: _WavyProgressPainter(
                progress: value,
                color: color,
                trackColor: trackColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WavyProgressPainter extends CustomPainter {
  const _WavyProgressPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final midY = size.height / 2;
    final amplitude = 4.2 * (1 - progress);
    final wavelength = 34.0;
    final phases = (size.width / wavelength).ceil() + 2;

    Path wave() {
      final path = Path()..moveTo(0, midY);
      if (amplitude <= 0.05) {
        path.lineTo(size.width, midY);
        return path;
      }
      for (var i = 0; i < phases; i++) {
        final startX = i * wavelength;
        final controlX = startX + wavelength / 2;
        final nextX = startX + wavelength;
        final up = i.isEven ? -amplitude : amplitude;
        path.quadraticBezierTo(controlX, midY + up * 2, nextX, midY);
      }
      return path;
    }

    final fullWave = wave();

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(fullWave, trackPaint);

    final x = size.width * progress;
    if (x <= 0.5) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, x, size.height));
    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(fullWave, activePaint);
    canvas.restore();

    // Leading dot gives the moving edge a soft landing point.
    final dotPaint = Paint()..color = color;
    final y = amplitude <= 0.05
        ? midY
        : midY + amplitude * math.sin(x / wavelength * math.pi * 2);
    canvas.drawCircle(Offset(x.clamp(0, size.width), y), 5.5, dotPaint);
  }

  @override
  bool shouldRepaint(_WavyProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
