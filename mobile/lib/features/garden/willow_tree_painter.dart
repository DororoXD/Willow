import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Draws the willow in the Figma style: a rounded, lobed canopy with hanging willow
/// strands, a slanted brown trunk and a soft shadow underneath.
///
/// * [stage]      0 Sprout, 1 Sapling, 2 Young Willow, 3 Mature Willow, 4 Grand Willow
/// * [leafHealth] 1.0 = lush green. Lower values (after missed days) fade the leaves toward
///                yellow-olive and thin out the hanging strands (Proposal Section 3.5.1).
/// * [waterFill]  0-1, today's water. Tints the shadow under the tree blue.
class WillowTreePainter extends CustomPainter {
  final int stage;
  final double leafHealth;
  final double waterFill;

  const WillowTreePainter({required this.stage, required this.leafHealth, required this.waterFill});

  // Healthy vs. neglected colours
  static const _topHealthy = Color(0xFF6E9E7B);
  static const _bottomHealthy = Color(0xFF3C6A50);
  static const _fringeHealthy = Color(0xFF5E8E6C);
  static const _topDry = Color(0xFFB9B37A);
  static const _bottomDry = Color(0xFF8E8A55);
  static const _fringeDry = Color(0xFFA7A06A);

  // Canopy lobes for each stage: (x offset, y offset, radius) as multiples of R
    static const _lobes = <int, List<List<double>>>{
    1: [
      [0, 0, .95],
    ],
    2: [
      [-.45, .10, .80],
      [.45, .08, .80],
      [0, -.30, .75],
    ],
    3: [
      [-.58, .12, .74],
      [.58, .10, .74],
      [-.18, -.30, .70],
      [.26, -.32, .64],
    ],
    4: [
      [-.72, .14, .72],
      [.74, .10, .74],
      [-.22, -.28, .68],
      [.32, -.36, .62],
      [0, .12, .70],
    ],
  };

  static const _scale = [0.0, .62, .78, .84, .90, 1.0];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final groundY = h * .93;
    final lh = leafHealth.clamp(0.0, 1.0);
    final s = stage.clamp(0, 5);
    final rng = math.Random(s * 131 + 7); // same layout every frame

    // ---- shadow (bluer when the tree has had water today) ----
    final shadowColor = Color.lerp(
      Colors.black.withValues(alpha: .18),
      WillowColors.dew.withValues(alpha: .35),
      waterFill.clamp(0.0, 1.0),
    )!;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, groundY), width: w * .32, height: h * .05),
      Paint()..color = shadowColor,
    );

    if (s == 0) {
      _drawSprout(canvas, cx, groundY, h, Color.lerp(_topDry, _topHealthy, lh)!);
      return;
    }

    final r = math.min(w * .19, h * .85 / 2.5) * _scale[s];
    final cy = groundY - 1.55 * r; // canopy centre
    final lobes = _lobes[math.min(s, 4)]!;
    final extent = lobes.map((l) => l[0].abs() + l[2]).reduce(math.max); // canopy half-width / R

    final topColor = Color.lerp(_topDry, _topHealthy, lh)!;
    final bottomColor = Color.lerp(_bottomDry, _bottomHealthy, lh)!;
    final fringeColor = Color.lerp(_fringeDry, _fringeHealthy, lh)!;

    _drawTrunk(canvas, cx, cy, groundY, r, w);
    _drawFringe(canvas, cx, cy, r, extent, s, lh, fringeColor, rng);
    _drawCanopy(canvas, cx, cy, r, extent, lobes, topColor, bottomColor, w);
  }

  void _drawTrunk(Canvas canvas, double cx, double cy, double groundY, double r, double w) {
    final trunk = Path()
      ..moveTo(cx - r * .05, groundY)
      ..quadraticBezierTo(cx - r * .02, cy + r, cx - r * .28, cy + r * .25)
      ..lineTo(cx - r * .05, cy + r * .20)
      ..quadraticBezierTo(cx + r * .12, cy + r * .95, cx + r * .30, groundY)
      ..close();
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7A5A44), Color(0xFF9C7A5C)],
      ).createShader(Rect.fromLTRB(0, cy, w, groundY));
    canvas.drawPath(trunk, paint);
  }

  void _drawFringe(Canvas canvas, double cx, double cy, double r, double extent, int s, double lh,
      Color color, math.Random rng) {
    final span = extent * .95 * r;
    final count = ((26 + s * 8) * (.35 + .65 * lh)).round(); // fewer strands when neglected
    final line = Paint()
      ..color = color.withValues(alpha: .9)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    final leaf = Paint()..color = color.withValues(alpha: .9);

    for (var i = 0; i < count; i++) {
      final f = -1 + 2 * (i + .5) / count; // -1 (left) .. 1 (right)
      final x = cx + f * span + (rng.nextDouble() - .5) * 4;
      final y0 = cy + r * .55 - r * .38 * f * f; // follows the curve of the canopy underside
      final len = r * (.30 + .40 * rng.nextDouble()) * (1 - .3 * f * f);
      canvas.drawLine(Offset(x, y0 - r * .1), Offset(x + (rng.nextDouble() - .5) * 2, y0 + len), line);
      for (var t = 4.0; t < len; t += 7) {
        canvas.drawOval(Rect.fromCenter(center: Offset(x, y0 + t), width: 2.2, height: 4.8), leaf);
      }
    }
  }

  void _drawCanopy(Canvas canvas, double cx, double cy, double r, double extent, List<List<double>> lobes,
      Color top, Color bottom, double w) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ).createShader(Rect.fromLTRB(0, cy - r * 1.1, w, cy + r * .7));

    // Rounded lobes (upper part of each circle)
    for (final l in lobes) {
      final rect = Rect.fromCircle(center: Offset(cx + l[0] * r, cy + l[1] * r), radius: l[2] * r);
      canvas.drawArc(rect, math.pi * .98, math.pi * 1.04, false, paint);
    }

    // Gently curved underside joining the lobes
    final e = extent * .96;
    final underside = Path()
      ..moveTo(cx - e * r, cy + r * .20)
      ..quadraticBezierTo(cx, cy + r * .75, cx + e * r, cy + r * .15)
      ..lineTo(cx + (e - .02) * r, cy - r * .10)
      ..lineTo(cx - (e - .02) * r, cy - r * .10)
      ..close();
    canvas.drawPath(underside, paint);

    // Soft highlight
    canvas.save();
    canvas.translate(cx - r * .45, cy - r * .30);
    canvas.rotate(-.3);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * .70, height: r * .32),
      Paint()..color = Colors.white.withValues(alpha: .07),
    );
    canvas.restore();
  }

  void _drawSprout(Canvas canvas, double cx, double groundY, double h, Color color) {
    final top = Offset(cx, groundY - h * .22);
    canvas.drawLine(
      Offset(cx, groundY),
      top,
      Paint()
        ..color = color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final leaf = Paint()..color = color;
    for (final dir in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(top.dx, top.dy + 6);
      canvas.rotate(dir * .9);
      canvas.drawOval(Rect.fromCenter(center: Offset(0, -h * .05), width: h * .06, height: h * .12), leaf);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant WillowTreePainter old) =>
      old.stage != stage || old.leafHealth != leafHealth || old.waterFill != waterFill;
}
