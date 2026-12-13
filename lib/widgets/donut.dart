import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'common.dart';

class Donut extends StatelessWidget {
  const Donut({
    super.key,
    required this.height,
    required this.fraction,
    required this.trackColor,
    required this.arcColor,
    this.onFractionChanged,
  });

  final double height;
  final double fraction;
  final Color trackColor;
  final Color arcColor;
  final ValueChanged<double>? onFractionChanged;

  static const width = 331.0;

  double _fractionAt(Offset p) {
    final c = Offset(width / 2, height / 2);
    final angle = math.atan2(p.dx - c.dx, -(p.dy - c.dy));
    final f = (angle < 0 ? angle + 2 * math.pi : angle) / (2 * math.pi);
    if (fraction > 0.85 && f < 0.15) return 1;
    if (fraction < 0.15 && f > 0.85) return 0;
    return f;
  }

  @override
  Widget build(BuildContext context) {
    final painter = CustomPaint(
      size: Size(width, height),
      painter: _DonutPainter(
        fraction: fraction,
        trackColor: trackColor,
        arcColor: arcColor,
        showHandle: onFractionChanged != null,
      ),
    );
    return Positioned(
      left: 32,
      top: 228,
      width: width,
      height: height,
      child: GestureDetector(
        onPanStart: onFractionChanged == null ? null : (d) => onFractionChanged!(_fractionAt(d.localPosition)),
        onPanUpdate: onFractionChanged == null ? null : (d) => onFractionChanged!(_fractionAt(d.localPosition)),
        child: Stack(
          children: [
            painter,
            Positioned(left: 0, top: (height - 328) / 2, child: svg('cake_slice', width: 331, height: 328)),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.fraction, required this.trackColor, required this.arcColor, required this.showHandle});

  final double fraction;
  final Color trackColor;
  final Color arcColor;
  final bool showHandle;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = Rect.fromLTRB(size.width * 0.1455, size.height * 0.1455, size.width * 0.8545, size.height * 0.8545);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 60;

    canvas.drawOval(oval, stroke..color = trackColor);

    final sweep = 2 * math.pi * fraction.clamp(0.0, 1.0);
    if (sweep > 0) {
      canvas.drawArc(
        oval,
        -math.pi / 2,
        sweep,
        false,
        stroke
          ..color = arcColor
          ..strokeCap = StrokeCap.round,
      );
    }

    if (showHandle) {
      final theta = sweep;
      final c = Offset(
        oval.center.dx + oval.width / 2 * math.sin(theta),
        oval.center.dy - oval.height / 2 * math.cos(theta),
      );
      canvas.drawCircle(c, 39.12, Paint()..color = AppColors.mint500);
      canvas.drawCircle(
        c,
        39.12 + 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.neutral100,
      );
      canvas.drawCircle(c, 9.03, Paint()..color = AppColors.white);
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.fraction != fraction || old.trackColor != trackColor || old.arcColor != arcColor;
}
