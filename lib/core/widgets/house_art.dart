import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Original programmatic artwork for this app's identity: a house tour.
/// Deep emerald + gold + ivory, blueprint floor-plan lines, house facades
/// with arched doors and a golden key. No stock images, no shared template
/// art: every section card is drawn here with its own roof and door.

/// Blueprint floor-plan backdrop: thin ivory walls, door swings and
/// dimension ticks on deep emerald. Used behind headers and heroes.
class BlueprintArt extends StatelessWidget {
  const BlueprintArt({super.key, this.height = 150});
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BlueprintPainter()),
    );
  }
}

class _BlueprintPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wall = Paint()
      ..color = AppColors.ivory.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final thin = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final w = size.width;
    final h = size.height;
    // Outer walls of the plan.
    canvas.drawRect(Rect.fromLTWH(w * 0.04, h * 0.10, w * 0.92, h * 0.80), wall);
    // Inner rooms.
    canvas.drawLine(Offset(w * 0.38, h * 0.10), Offset(w * 0.38, h * 0.58), wall);
    canvas.drawLine(Offset(w * 0.04, h * 0.58), Offset(w * 0.38, h * 0.58), wall);
    canvas.drawLine(Offset(w * 0.68, h * 0.10), Offset(w * 0.68, h * 0.90), wall);
    canvas.drawLine(Offset(w * 0.38, h * 0.74), Offset(w * 0.68, h * 0.74), wall);
    // Door swings (quarter arcs) in gold.
    for (final c in [
      Offset(w * 0.38, h * 0.58),
      Offset(w * 0.68, h * 0.74),
      Offset(w * 0.20, h * 0.90),
    ]) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: h * 0.20),
        -math.pi / 2,
        math.pi / 2,
        false,
        thin,
      );
      canvas.drawLine(c, c + Offset(0, -h * 0.20), thin);
    }
    // Windows: double ticks on the outer walls.
    for (final x in [0.14, 0.52, 0.82]) {
      canvas.drawLine(Offset(w * x, h * 0.07), Offset(w * x, h * 0.13), thin);
      canvas.drawLine(
          Offset(w * (x + 0.05), h * 0.07), Offset(w * (x + 0.05), h * 0.13), thin);
    }
    // Dimension line with end ticks along the bottom.
    final y = h * 0.97;
    canvas.drawLine(Offset(w * 0.04, y), Offset(w * 0.96, y), thin);
    for (final x in [0.04, 0.38, 0.68, 0.96]) {
      canvas.drawLine(Offset(w * x, y - 4), Offset(w * x, y + 4), thin);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A wide house-facade strip for a section ("room") card. [variant] changes
/// the roof shape, door side and window count so no two rooms look alike.
class FacadeArt extends StatelessWidget {
  const FacadeArt({super.key, required this.variant, this.height = 92});
  final int variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _FacadePainter(variant)),
    );
  }
}

class _FacadePainter extends CustomPainter {
  _FacadePainter(this.variant);
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final emerald = Paint()..color = AppColors.emerald;
    final emeraldDeep = Paint()..color = AppColors.emeraldDeep;
    final gold = Paint()..color = AppColors.gold;
    final ivory = Paint()..color = AppColors.ivory;
    final line = Paint()
      ..color = AppColors.ivory.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Sky band: emerald with faint blueprint grid.
    canvas.drawRect(Offset.zero & size, emeraldDeep);
    for (var x = 0.0; x < w; x += 26) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), line);
    }
    for (var y = 0.0; y < h; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(w, y), line);
    }

    final base = h * 0.94;
    final left = w * 0.10;
    final right = w * 0.90;
    final wallTop = h * 0.42;
    // Walls.
    canvas.drawRect(Rect.fromLTRB(left, wallTop, right, base), ivory);
    // Roof: gable, hip or flat-with-parapet by variant.
    final roof = Path();
    switch (variant % 3) {
      case 0: // tall gable
        roof
          ..moveTo(left - w * 0.04, wallTop)
          ..lineTo(w * 0.5, h * 0.06)
          ..lineTo(right + w * 0.04, wallTop)
          ..close();
      case 1: // hip roof
        roof
          ..moveTo(left - w * 0.04, wallTop)
          ..lineTo(w * 0.30, h * 0.14)
          ..lineTo(w * 0.70, h * 0.14)
          ..lineTo(right + w * 0.04, wallTop)
          ..close();
      default: // stepped parapet
        roof
          ..moveTo(left - w * 0.02, wallTop)
          ..lineTo(left - w * 0.02, h * 0.24)
          ..lineTo(w * 0.34, h * 0.24)
          ..lineTo(w * 0.34, h * 0.12)
          ..lineTo(w * 0.66, h * 0.12)
          ..lineTo(w * 0.66, h * 0.24)
          ..lineTo(right + w * 0.02, h * 0.24)
          ..lineTo(right + w * 0.02, wallTop)
          ..close();
    }
    canvas.drawPath(roof, gold);
    // Chimney on some variants.
    if (variant % 2 == 0) {
      canvas.drawRect(
          Rect.fromLTWH(w * 0.72, h * 0.10, w * 0.05, h * 0.22), emerald);
    }
    // Arched front door, side alternates; gold knob.
    final doorCx = variant.isEven ? w * 0.30 : w * 0.70;
    final doorW = math.min(w * 0.13, h * 0.62);
    final doorTop = h * 0.52;
    final door = Path()
      ..moveTo(doorCx - doorW / 2, base)
      ..lineTo(doorCx - doorW / 2, doorTop + doorW / 2)
      ..arcToPoint(Offset(doorCx + doorW / 2, doorTop + doorW / 2),
          radius: Radius.circular(doorW / 2))
      ..lineTo(doorCx + doorW / 2, base)
      ..close();
    canvas.drawPath(door, emerald);
    canvas.drawCircle(Offset(doorCx + doorW * 0.28, h * 0.76), 3.2, gold);
    // Windows with gold frames and cross bars.
    final winXs = variant.isEven ? [0.52, 0.72] : [0.20, 0.42];
    for (final fx in winXs) {
      final r = Rect.fromLTWH(w * fx, h * 0.54, w * 0.12, h * 0.26);
      canvas.drawRect(r, gold);
      canvas.drawRect(r.deflate(3), emeraldDeep);
      canvas.drawLine(r.centerLeft, r.centerRight,
          Paint()..color = AppColors.gold..strokeWidth = 2);
      canvas.drawLine(r.topCenter, r.bottomCenter,
          Paint()..color = AppColors.gold..strokeWidth = 2);
    }
    // Path stones to the door.
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(doorCx, base + 2 + i * 1.5),
            width: doorW * (0.9 - i * 0.18),
            height: 4),
        gold,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FacadePainter old) => old.variant != variant;
}

/// The golden key: ring, shaft and two teeth, drawn big for heroes.
class GoldenKeyArt extends StatelessWidget {
  const GoldenKeyArt({super.key, this.size = 120});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _KeyPainter()),
    );
  }
}

class _KeyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09
      ..strokeCap = StrokeCap.round;
    final s = size.width;
    // Ring.
    canvas.drawCircle(Offset(s * 0.34, s * 0.34), s * 0.22, gold);
    // Shaft diagonal to bottom-right.
    canvas.drawLine(Offset(s * 0.49, s * 0.49), Offset(s * 0.86, s * 0.86), gold);
    // Teeth.
    canvas.drawLine(Offset(s * 0.70, s * 0.70), Offset(s * 0.86, s * 0.62), gold);
    canvas.drawLine(Offset(s * 0.82, s * 0.82), Offset(s * 0.96, s * 0.72), gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
