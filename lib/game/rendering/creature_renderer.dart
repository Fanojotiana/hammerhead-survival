import 'dart:math' as math;
import 'dart:ui';

import '../config/game_config.dart';
import '../config/shark_species.dart';

/// Dessin vectoriel des créatures (vue de dessus).
///
/// Toutes les créatures sont dessinées centrées sur l'origine et orientées
/// vers +x : l'appelant applique translation et rotation.
class CreatureRenderer {
  CreatureRenderer._();

  static final Paint _fill = Paint()..isAntiAlias = true;
  static final Paint _stroke = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // ---------------------------------------------------------------------------
  // Ombre portée
  // ---------------------------------------------------------------------------

  static final Paint _shadowPaint = Paint()
    ..color = const Color(0x33000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

  static void drawShadow(Canvas c, double length, double width) {
    c.drawOval(
      Rect.fromCenter(
        center: const Offset(8, 14),
        width: length,
        height: width,
      ),
      _shadowPaint,
    );
  }

  // ---------------------------------------------------------------------------
  // Requin-marteau (joueur)
  // ---------------------------------------------------------------------------

  static void drawHammerhead(
    Canvas c, {
    required double length,
    required double time,
    double swimSpeed = 1,
    double bite = 0,
    double opacity = 1,
    bool sprinting = false,
  }) {
    final u = length / 100;
    final wag =
        math.sin(time * (6 + swimSpeed * 6)) * (0.18 + swimSpeed * 0.12);

    final base = Color.fromRGBO(128, 147, 168, opacity);
    final dark = Color.fromRGBO(84, 101, 122, opacity);
    final outline = Color.fromRGBO(38, 50, 64, 0.7 * opacity);

    // Queue (pivote autour de la base)
    c.save();
    c.translate(-36 * u, 0);
    c.rotate(wag);
    final tail = Path()
      ..moveTo(2 * u, -3 * u)
      ..quadraticBezierTo(-12 * u, -7 * u, -26 * u, -19 * u)
      ..quadraticBezierTo(-20 * u, -5 * u, -22 * u, 0)
      ..quadraticBezierTo(-20 * u, 4 * u, -24 * u, 12 * u)
      ..quadraticBezierTo(-12 * u, 5 * u, 2 * u, 3 * u)
      ..close();
    _fill.color = dark;
    c.drawPath(tail, _fill);
    _stroke
      ..color = outline
      ..strokeWidth = 1.2 * u;
    c.drawPath(tail, _stroke);
    c.restore();

    // Nageoires pectorales
    final finFlap = math.sin(time * 3) * 2 * u;
    for (final s in const [-1.0, 1.0]) {
      final fin = Path()
        ..moveTo(14 * u, s * 8 * u)
        ..quadraticBezierTo(
          4 * u,
          s * (24 * u + finFlap),
          -8 * u,
          s * (29 * u + finFlap),
        )
        ..quadraticBezierTo(-1 * u, s * 17 * u, 0, s * 8 * u)
        ..close();
      _fill.color = dark;
      c.drawPath(fin, _fill);
      c.drawPath(fin, _stroke);
      // Pelviennes
      final pelvic = Path()
        ..moveTo(-18 * u, s * 6 * u)
        ..lineTo(-27 * u, s * 13 * u)
        ..lineTo(-24 * u, s * 4 * u)
        ..close();
      c.drawPath(pelvic, _fill);
    }

    // Corps
    final body = Path()
      ..moveTo(-38 * u, 0)
      ..cubicTo(-30 * u, -6 * u, -10 * u, -11 * u, 8 * u, -11 * u)
      ..cubicTo(20 * u, -11 * u, 27 * u, -7 * u, 32 * u, -5 * u)
      ..lineTo(32 * u, 5 * u)
      ..cubicTo(27 * u, 7 * u, 20 * u, 11 * u, 8 * u, 11 * u)
      ..cubicTo(-10 * u, 11 * u, -30 * u, 6 * u, -38 * u, 0)
      ..close();
    _fill.shader = Gradient.linear(
      Offset(0, -11 * u),
      Offset(0, 11 * u),
      [base, dark, base],
      const [0.0, 0.5, 1.0],
    );
    c.drawPath(body, _fill);
    _fill.shader = null;
    c.drawPath(body, _stroke);

    // Céphalofoil (tête en marteau)
    final head = Path()
      ..moveTo(29 * u, 0)
      ..lineTo(29 * u, -6 * u)
      ..quadraticBezierTo(29 * u, -21 * u, 32 * u, -27 * u)
      ..quadraticBezierTo(35 * u, -31 * u, 39 * u, -28 * u)
      ..quadraticBezierTo(42 * u, -15 * u, 46 * u, -7 * u)
      ..quadraticBezierTo(48.5 * u, 0, 46 * u, 7 * u)
      ..quadraticBezierTo(42 * u, 15 * u, 39 * u, 28 * u)
      ..quadraticBezierTo(35 * u, 31 * u, 32 * u, 27 * u)
      ..quadraticBezierTo(29 * u, 21 * u, 29 * u, 6 * u)
      ..close();
    _fill.shader = Gradient.linear(Offset(29 * u, 0), Offset(48 * u, 0), [
      dark,
      base,
    ]);
    c.drawPath(head, _fill);
    _fill.shader = null;
    c.drawPath(head, _stroke);

    // Yeux aux extrémités
    for (final s in const [-1.0, 1.0]) {
      _fill.color = Color.fromRGBO(16, 22, 30, opacity);
      c.drawCircle(Offset(35.5 * u, s * 27 * u), 2.6 * u, _fill);
      _fill.color = Color.fromRGBO(255, 255, 255, 0.8 * opacity);
      c.drawCircle(Offset(36.3 * u, s * 26.2 * u), 0.9 * u, _fill);
    }

    // Arête dorsale
    final dorsal = Path()
      ..moveTo(16 * u, 0)
      ..quadraticBezierTo(4 * u, -3.5 * u, -10 * u, -0.8 * u)
      ..lineTo(-10 * u, 0.8 * u)
      ..quadraticBezierTo(4 * u, 3.5 * u, 16 * u, 0)
      ..close();
    _fill.color = Color.fromRGBO(52, 66, 82, opacity);
    c.drawPath(dorsal, _fill);

    // Branchies
    _stroke
      ..color = Color.fromRGBO(40, 52, 66, 0.5 * opacity)
      ..strokeWidth = 0.8 * u;
    for (var i = 0; i < 3; i++) {
      final x = 22 * u - i * 3 * u;
      c.drawLine(Offset(x, -9 * u), Offset(x - 1.5 * u, -6 * u), _stroke);
      c.drawLine(Offset(x, 9 * u), Offset(x - 1.5 * u, 6 * u), _stroke);
    }

    // Morsure
    if (bite > 0) {
      final open = math.sin(bite * math.pi);
      _stroke
        ..color = Color.fromRGBO(255, 255, 255, 0.85 * open * opacity)
        ..strokeWidth = 3 * u;
      final r = Rect.fromCircle(
        center: Offset(50 * u, 0),
        radius: 14 * u + open * 6 * u,
      );
      c.drawArc(r, -0.9, 1.8, false, _stroke);
      _stroke.strokeWidth = 2 * u;
      for (var i = -2; i <= 2; i++) {
        final a = i * 0.32;
        final p1 =
            Offset(50 * u, 0) +
            Offset(math.cos(a), math.sin(a)) * (14 * u + open * 6 * u);
        final p2 = p1 - Offset(math.cos(a), math.sin(a)) * 5 * u;
        c.drawLine(p1, p2, _stroke);
      }
    }

    if (sprinting) {
      _stroke
        ..color = Color.fromRGBO(253, 216, 53, 0.35 * opacity)
        ..strokeWidth = 2 * u;
      c.drawPath(body, _stroke);
    }
  }

  // ---------------------------------------------------------------------------
  // Poissons
  // ---------------------------------------------------------------------------

  static void drawFish(
    Canvas c,
    FishType type,
    double length,
    double time,
    double seed,
  ) {
    final u = length / 100;
    final wag = math.sin(time * 10 + seed) * 0.35;

    final (Color back, Color side, Color fin) = switch (type) {
      FishType.sardine => (
        const Color(0xFF5C7EA6),
        const Color(0xFFC9D8EA),
        const Color(0xFF8FA9C8),
      ),
      FishType.mackerel => (
        const Color(0xFF2F6B66),
        const Color(0xFF9BC7C0),
        const Color(0xFF4E8F8A),
      ),
      FishType.tuna => (
        const Color(0xFF1F3A63),
        const Color(0xFF7D93B5),
        const Color(0xFFFFC107),
      ),
      FishType.goldenFish => (
        const Color(0xFFFFA000),
        const Color(0xFFFFF176),
        const Color(0xFFFFCA28),
      ),
    };

    if (type == FishType.goldenFish) {
      final glow = 0.35 + 0.15 * math.sin(time * 4 + seed);
      _fill
        ..color = Color.fromRGBO(255, 213, 79, glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      c.drawCircle(Offset.zero, 50 * u, _fill);
      _fill.maskFilter = null;
    }

    // Queue
    c.save();
    c.translate(-30 * u, 0);
    c.rotate(wag);
    final tail = Path()
      ..moveTo(4 * u, 0)
      ..lineTo(-22 * u, -18 * u)
      ..quadraticBezierTo(-14 * u, 0, -22 * u, 18 * u)
      ..close();
    _fill.color = fin;
    c.drawPath(tail, _fill);
    c.restore();

    final w = type == FishType.tuna ? 19.0 : 15.0;

    // Nageoires latérales
    _fill.color = fin.withValues(alpha: 0.85);
    for (final s in const [-1.0, 1.0]) {
      final p = Path()
        ..moveTo(12 * u, s * w * 0.6 * u)
        ..lineTo(-2 * u, s * (w + 9) * u)
        ..lineTo(2 * u, s * w * 0.5 * u)
        ..close();
      c.drawPath(p, _fill);
    }

    // Corps
    final bodyRect = Rect.fromCenter(
      center: Offset(4 * u, 0),
      width: 76 * u,
      height: w * 2 * u,
    );
    _fill.shader = Gradient.linear(
      Offset(0, -w * u),
      Offset(0, w * u),
      [side, back, side],
      const [0.0, 0.5, 1.0],
    );
    c.drawOval(bodyRect, _fill);
    _fill.shader = null;

    // Motifs
    if (type == FishType.mackerel) {
      _stroke
        ..color = const Color(0xFF173B38)
        ..strokeWidth = 2 * u;
      for (var i = 0; i < 4; i++) {
        final x = 18 * u - i * 11 * u;
        final p = Path()
          ..moveTo(x, -6 * u)
          ..quadraticBezierTo(x - 4 * u, 0, x, 6 * u);
        c.drawPath(p, _stroke);
      }
    } else if (type == FishType.tuna) {
      _fill.color = fin;
      for (var i = 0; i < 4; i++) {
        final x = -12 * u - i * 5 * u;
        c.drawCircle(Offset(x, 0), 1.6 * u, _fill);
      }
    } else if (type == FishType.goldenFish) {
      final sparkle = (math.sin(time * 6 + seed) + 1) / 2;
      _fill.color = Color.fromRGBO(255, 255, 255, 0.5 + 0.5 * sparkle);
      _drawStar(c, Offset(8 * u, -4 * u), 5 * u * (0.6 + 0.4 * sparkle));
    }

    // Yeux
    for (final s in const [-1.0, 1.0]) {
      _fill.color = const Color(0xFFFFFFFF);
      c.drawCircle(Offset(30 * u, s * (w - 6) * u), 4 * u, _fill);
      _fill.color = const Color(0xFF101010);
      c.drawCircle(Offset(31 * u, s * (w - 6) * u), 2.2 * u, _fill);
    }
  }

  // ---------------------------------------------------------------------------
  // Prédateurs
  // ---------------------------------------------------------------------------

  static void drawPredator(
    Canvas c,
    PredatorType type,
    double length,
    double time,
    double seed, {
    bool angry = false,
  }) {
    switch (type) {
      case PredatorType.greatWhiteShark:
        _drawGreatWhite(c, length, time, seed, angry);
      case PredatorType.orca:
        _drawOrca(c, length, time, seed, angry);
      case PredatorType.giantJellyfish:
        _drawJellyfish(c, length, time, seed);
      case PredatorType.fishingNet:
        _drawNet(c, length, time, seed);
      case PredatorType.bullShark:
        _drawBullShark(c, length, time, seed, angry);
    }
  }

  static void _drawGreatWhite(
    Canvas c,
    double length,
    double time,
    double seed,
    bool angry,
  ) {
    final u = length / 100;
    final wag = math.sin(time * (angry ? 11 : 6) + seed) * 0.25;
    const back = Color(0xFF5F6A75);
    const side = Color(0xFF9AA5AF);
    const outline = Color(0xB3222A32);

    _stroke
      ..color = outline
      ..strokeWidth = 1 * u;

    c.save();
    c.translate(-36 * u, 0);
    c.rotate(wag);
    final tail = Path()
      ..moveTo(2 * u, -3 * u)
      ..quadraticBezierTo(-10 * u, -8 * u, -20 * u, -22 * u)
      ..quadraticBezierTo(-14 * u, -4 * u, -16 * u, 0)
      ..quadraticBezierTo(-14 * u, 4 * u, -20 * u, 20 * u)
      ..quadraticBezierTo(-10 * u, 8 * u, 2 * u, 3 * u)
      ..close();
    _fill.color = back;
    c.drawPath(tail, _fill);
    c.drawPath(tail, _stroke);
    c.restore();

    for (final s in const [-1.0, 1.0]) {
      final fin = Path()
        ..moveTo(16 * u, s * 10 * u)
        ..quadraticBezierTo(2 * u, s * 28 * u, -10 * u, s * 32 * u)
        ..quadraticBezierTo(-2 * u, s * 18 * u, -2 * u, s * 10 * u)
        ..close();
      _fill.color = back;
      c.drawPath(fin, _fill);
      c.drawPath(fin, _stroke);
    }

    final body = Path()
      ..moveTo(50 * u, 0)
      ..quadraticBezierTo(46 * u, -10 * u, 26 * u, -14 * u)
      ..cubicTo(6 * u, -16 * u, -24 * u, -10 * u, -38 * u, -3 * u)
      ..lineTo(-38 * u, 3 * u)
      ..cubicTo(-24 * u, 10 * u, 6 * u, 16 * u, 26 * u, 14 * u)
      ..quadraticBezierTo(46 * u, 10 * u, 50 * u, 0)
      ..close();
    _fill.shader = Gradient.linear(
      Offset(0, -15 * u),
      Offset(0, 15 * u),
      [side, back, side],
      const [0.0, 0.5, 1.0],
    );
    c.drawPath(body, _fill);
    _fill.shader = null;
    c.drawPath(body, _stroke);

    // Aileron dorsal
    final dorsal = Path()
      ..moveTo(14 * u, 0)
      ..lineTo(-6 * u, -2.5 * u)
      ..lineTo(-6 * u, 2.5 * u)
      ..close();
    _fill.color = const Color(0xFF3E4750);
    c.drawPath(dorsal, _fill);

    // Branchies
    _stroke.strokeWidth = 0.9 * u;
    for (var i = 0; i < 4; i++) {
      final x = 26 * u - i * 3 * u;
      c.drawLine(Offset(x, -12 * u), Offset(x - 2 * u, -8 * u), _stroke);
      c.drawLine(Offset(x, 12 * u), Offset(x - 2 * u, 8 * u), _stroke);
    }

    _drawPredatorEyes(c, Offset(38 * u, 7 * u), 2.2 * u, angry);
  }

  static void _drawOrca(
    Canvas c,
    double length,
    double time,
    double seed,
    bool angry,
  ) {
    final u = length / 100;
    final wag = math.sin(time * (angry ? 9 : 5) + seed) * 0.22;
    const black = Color(0xFF14171B);
    const white = Color(0xFFF2F4F5);

    c.save();
    c.translate(-36 * u, 0);
    c.rotate(wag);
    final flukes = Path()
      ..moveTo(2 * u, 0)
      ..quadraticBezierTo(-6 * u, -6 * u, -16 * u, -20 * u)
      ..quadraticBezierTo(-12 * u, -6 * u, -18 * u, 0)
      ..quadraticBezierTo(-12 * u, 6 * u, -16 * u, 20 * u)
      ..quadraticBezierTo(-6 * u, 6 * u, 2 * u, 0)
      ..close();
    _fill.color = black;
    c.drawPath(flukes, _fill);
    c.restore();

    for (final s in const [-1.0, 1.0]) {
      c.save();
      c.translate(16 * u, s * 13 * u);
      c.rotate(s * 0.7 + math.sin(time * 2 + seed) * 0.1 * s);
      _fill.color = black;
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-6 * u, s * 6 * u),
          width: 14 * u,
          height: 22 * u,
        ),
        _fill,
      );
      c.restore();
    }

    final body = Path()
      ..moveTo(48 * u, 0)
      ..cubicTo(46 * u, -14 * u, 24 * u, -18 * u, 4 * u, -17 * u)
      ..cubicTo(-18 * u, -15 * u, -32 * u, -8 * u, -38 * u, -2 * u)
      ..lineTo(-38 * u, 2 * u)
      ..cubicTo(-32 * u, 8 * u, -18 * u, 15 * u, 4 * u, 17 * u)
      ..cubicTo(24 * u, 18 * u, 46 * u, 14 * u, 48 * u, 0)
      ..close();
    _fill.color = black;
    c.drawPath(body, _fill);

    // Selle grise et taches blanches
    _fill.color = const Color(0xFF6B7178);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(-10 * u, 0),
        width: 18 * u,
        height: 12 * u,
      ),
      _fill,
    );
    _fill.color = black;
    c.drawOval(
      Rect.fromCenter(center: Offset(-6 * u, 0), width: 16 * u, height: 4 * u),
      _fill,
    );
    _fill.color = white;
    for (final s in const [-1.0, 1.0]) {
      c.save();
      c.translate(28 * u, s * 11 * u);
      c.rotate(s * 0.25);
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 14 * u, height: 6 * u),
        _fill,
      );
      c.restore();
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-22 * u, s * 10 * u),
          width: 16 * u,
          height: 5 * u,
        ),
        _fill,
      );
    }
    _drawPredatorEyes(c, Offset(33 * u, 8 * u), 1.8 * u, angry);
  }

  static void _drawJellyfish(
    Canvas c,
    double length,
    double time,
    double seed,
  ) {
    final u = length / 100;
    final pulse = 1 + 0.08 * math.sin(time * 3 + seed);
    final bell = 34 * u * pulse;

    // Tentacules ondulantes
    _stroke
      ..strokeWidth = 2 * u
      ..color = const Color(0x99F48FB1);
    for (var i = 0; i < 10; i++) {
      final a = i / 10 * math.pi * 2 + seed;
      final dir = Offset(math.cos(a), math.sin(a));
      final perp = Offset(-dir.dy, dir.dx);
      final path = Path()..moveTo(dir.dx * bell * 0.9, dir.dy * bell * 0.9);
      for (var k = 1; k <= 6; k++) {
        final d = bell + k * 6 * u;
        final wave = math.sin(time * 4 + k * 0.9 + i) * 4 * u;
        final p = dir * d + perp * wave;
        path.lineTo(p.dx, p.dy);
      }
      c.drawPath(path, _stroke);
    }

    // Lueur
    _fill
      ..color = const Color(0x55E040FB)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    c.drawCircle(Offset.zero, bell * 1.15, _fill);
    _fill.maskFilter = null;

    // Ombrelle
    _fill.shader = Gradient.radial(
      Offset(-bell * 0.2, -bell * 0.2),
      bell * 1.2,
      const [Color(0xDDF8BBD0), Color(0xAACE93D8), Color(0x887B1FA2)],
      const [0.0, 0.6, 1.0],
    );
    c.drawCircle(Offset.zero, bell, _fill);
    _fill.shader = null;

    // Gonades en trèfle
    _stroke
      ..strokeWidth = 2.2 * u
      ..color = const Color(0xCCAD1457);
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2 + time * 0.3;
      c.drawCircle(
        Offset(math.cos(a), math.sin(a)) * bell * 0.32,
        bell * 0.18,
        _stroke,
      );
    }
    _stroke
      ..strokeWidth = 1.5 * u
      ..color = const Color(0x66FFFFFF);
    c.drawCircle(Offset.zero, bell * 0.95, _stroke);
  }

  static void _drawNet(Canvas c, double length, double time, double seed) {
    final half = length * 0.42;
    c.save();
    c.rotate(math.sin(time * 0.7 + seed) * 0.12);

    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: half * 2, height: half * 2),
      Radius.circular(half * 0.25),
    );
    _fill.color = const Color(0x22D7CCA0);
    c.drawRRect(rect, _fill);

    c.save();
    c.clipRRect(rect);
    _stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xCCCDB98A);
    const cells = 8;
    final step = half * 2 / cells;
    for (var i = 0; i <= cells * 2; i++) {
      final d = -half * 2 + i * step;
      final sag = math.sin(time * 1.5 + i) * 2;
      c.drawLine(
        Offset(-half + d, -half + sag),
        Offset(-half + d + half * 2, half + sag),
        _stroke,
      );
      c.drawLine(
        Offset(-half + d, half - sag),
        Offset(-half + d + half * 2, -half - sag),
        _stroke,
      );
    }
    c.restore();

    _stroke
      ..strokeWidth = 3.5
      ..color = const Color(0xFF8D6E63);
    c.drawRRect(rect, _stroke);

    // Flotteurs
    _fill.color = const Color(0xFFFF7043);
    for (final p in [
      Offset(-half, -half),
      Offset(half, -half),
      Offset(-half, half),
      Offset(half, half),
      Offset(0, -half),
      Offset(0, half),
    ]) {
      c.drawCircle(p, 5.5, _fill);
    }
    _fill.color = const Color(0xFFFFFFFF);
    for (final p in [
      Offset(-half, -half),
      Offset(half, -half),
      Offset(-half, half),
      Offset(half, half),
    ]) {
      c.drawCircle(p + const Offset(-1.5, -1.5), 1.6, _fill);
    }
    c.restore();
  }

  static void _drawPredatorEyes(Canvas c, Offset pos, double r, bool angry) {
    for (final s in const [-1.0, 1.0]) {
      final p = Offset(pos.dx, pos.dy * s);
      if (angry) {
        _fill
          ..color = const Color(0x99FF1744)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        c.drawCircle(p, r * 2.4, _fill);
        _fill.maskFilter = null;
      }
      _fill.color = angry ? const Color(0xFFFF1744) : const Color(0xFF0A0A0A);
      c.drawCircle(p, r, _fill);
    }
  }

  static void _drawStar(Canvas c, Offset center, double r) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final rr = i.isEven ? r : r * 0.35;
      final p = center + Offset(math.cos(a), math.sin(a)) * rr;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    c.drawPath(path, _fill);
  }

  // ---------------------------------------------------------------------------
  // Requins jouables
  // ---------------------------------------------------------------------------

  /// Dessine le requin du joueur selon son espèce.
  static void drawPlayerShark(
    Canvas c,
    SharkSpecies species, {
    required double time,
    double swimSpeed = 1,
    double bite = 0,
    double opacity = 1,
    bool sprinting = false,
  }) {
    switch (species) {
      case SharkSpecies.hammerhead:
        drawHammerhead(
          c,
          length: species.length,
          time: time,
          swimSpeed: swimSpeed,
          bite: bite,
          opacity: opacity,
          sprinting: sprinting,
        );
        return;
      case SharkSpecies.sawshark:
        _drawSawshark(c, species.length, time, swimSpeed, bite, opacity);
      case SharkSpecies.mako:
        _drawMako(c, species.length, time, swimSpeed, bite, opacity);
      case SharkSpecies.tiger:
        _drawTiger(c, species.length, time, swimSpeed, bite, opacity);
    }
    if (sprinting) {
      _fill
        ..color = Color.fromRGBO(253, 216, 53, 0.18 * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      c.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: species.length * 0.9,
          height: species.length * 0.3,
        ),
        _fill,
      );
      _fill.maskFilter = null;
    }
  }

  static Color _a(Color col, double opacity) =>
      col.withValues(alpha: col.a * opacity);

  /// Queue articulée commune.
  static void _sharkTail(
    Canvas c,
    double u,
    double baseX,
    double wag,
    Color color,
    Color outline, {
    double size = 1,
    bool lunate = false,
  }) {
    c.save();
    c.translate(baseX, 0);
    c.rotate(wag);
    final s = size;
    final tail = Path()..moveTo(2 * u, -3 * u);
    if (lunate) {
      tail
        ..quadraticBezierTo(-8 * u * s, -10 * u * s, -18 * u * s, -22 * u * s)
        ..quadraticBezierTo(-12 * u * s, -4 * u * s, -12 * u * s, 0)
        ..quadraticBezierTo(-12 * u * s, 4 * u * s, -18 * u * s, 22 * u * s)
        ..quadraticBezierTo(-8 * u * s, 10 * u * s, 2 * u, 3 * u);
    } else {
      tail
        ..quadraticBezierTo(-12 * u * s, -7 * u * s, -26 * u * s, -19 * u * s)
        ..quadraticBezierTo(-20 * u * s, -5 * u * s, -22 * u * s, 0)
        ..quadraticBezierTo(-20 * u * s, 4 * u * s, -24 * u * s, 12 * u * s)
        ..quadraticBezierTo(-12 * u * s, 5 * u * s, 2 * u, 3 * u);
    }
    tail.close();
    _fill.color = color;
    c.drawPath(tail, _fill);
    _stroke
      ..color = outline
      ..strokeWidth = 1.1 * u;
    c.drawPath(tail, _stroke);
    c.restore();
  }

  static void _pectorals(
    Canvas c,
    double u,
    double x,
    double span,
    double sweep,
    Color color,
    Color outline,
    double flap,
  ) {
    for (final s in const [-1.0, 1.0]) {
      final fin = Path()
        ..moveTo(x * u, s * 7 * u)
        ..quadraticBezierTo(
          (x - sweep * 0.5) * u,
          s * (span * 0.8 * u + flap),
          (x - sweep) * u,
          s * (span * u + flap),
        )
        ..quadraticBezierTo(
          (x - sweep * 0.6) * u,
          s * span * 0.55 * u,
          (x - 13) * u,
          s * 7 * u,
        )
        ..close();
      _fill.color = color;
      c.drawPath(fin, _fill);
      _stroke
        ..color = outline
        ..strokeWidth = 1 * u;
      c.drawPath(fin, _stroke);
    }
  }

  static void _eyes(
    Canvas c,
    double u,
    double x,
    double y,
    double r,
    double o,
  ) {
    for (final s in const [-1.0, 1.0]) {
      _fill.color = Color.fromRGBO(10, 14, 20, o);
      c.drawCircle(Offset(x * u, s * y * u), r * u, _fill);
      _fill.color = Color.fromRGBO(255, 255, 255, 0.7 * o);
      c.drawCircle(
        Offset((x + 0.4) * u, s * (y - 0.4) * u),
        r * 0.35 * u,
        _fill,
      );
    }
  }

  static void _biteArc(
    Canvas c,
    double u,
    double x,
    double bite,
    double o, {
    double radius = 14,
  }) {
    if (bite <= 0) return;
    final open = math.sin(bite * math.pi);
    _stroke
      ..color = Color.fromRGBO(255, 255, 255, 0.85 * open * o)
      ..strokeWidth = 3 * u;
    final r = Rect.fromCircle(
      center: Offset(x * u, 0),
      radius: (radius + open * 6) * u,
    );
    c.drawArc(r, -0.9, 1.8, false, _stroke);
  }

  static void _drawSawshark(
    Canvas c,
    double length,
    double time,
    double speed,
    double bite,
    double o,
  ) {
    final u = length / 100;
    final wag = math.sin(time * (6 + speed * 6)) * (0.18 + speed * 0.12);
    final back = _a(const Color(0xFF7E6A4E), o);
    final side = _a(const Color(0xFFCDB894), o);
    final outline = Color.fromRGBO(50, 38, 24, 0.7 * o);

    _sharkTail(c, u, -34 * u, wag, back, outline, size: 0.9);
    _pectorals(c, u, 8, 20, 18, back, outline, math.sin(time * 3) * 1.5 * u);

    // Corps fin et aplati
    final body = Path()
      ..moveTo(-36 * u, 0)
      ..cubicTo(-26 * u, -6 * u, -6 * u, -9 * u, 10 * u, -9 * u)
      ..quadraticBezierTo(20 * u, -8 * u, 24 * u, -3 * u)
      ..lineTo(24 * u, 3 * u)
      ..quadraticBezierTo(20 * u, 8 * u, 10 * u, 9 * u)
      ..cubicTo(-6 * u, 9 * u, -26 * u, 6 * u, -36 * u, 0)
      ..close();
    _fill.shader = Gradient.linear(
      Offset(0, -9 * u),
      Offset(0, 9 * u),
      [side, back, side],
      const [0, 0.5, 1],
    );
    c.drawPath(body, _fill);
    _fill.shader = null;
    _stroke
      ..color = outline
      ..strokeWidth = 1 * u;
    c.drawPath(body, _stroke);

    // Taches
    _fill.color = Color.fromRGBO(90, 70, 45, 0.5 * o);
    for (var i = 0; i < 6; i++) {
      c.drawCircle(
        Offset((-24 + i * 7) * u, (i.isEven ? -3 : 3) * u),
        1.6 * u,
        _fill,
      );
    }

    // Rostre-scie
    final saw = Path()
      ..moveTo(22 * u, -3 * u)
      ..lineTo(62 * u, -1.6 * u)
      ..quadraticBezierTo(64 * u, 0, 62 * u, 1.6 * u)
      ..lineTo(22 * u, 3 * u)
      ..close();
    _fill.color = _a(const Color(0xFF9C8560), o);
    c.drawPath(saw, _fill);
    c.drawPath(saw, _stroke);
    // Dents
    _stroke
      ..color = Color.fromRGBO(245, 240, 225, o)
      ..strokeWidth = 1.1 * u;
    for (var i = 0; i < 9; i++) {
      final x = (26 + i * 4.2) * u;
      final w = 3 * u - i * 0.12 * u;
      c.drawLine(Offset(x, -2.6 * u), Offset(x + 1 * u, -2.6 * u - w), _stroke);
      c.drawLine(Offset(x, 2.6 * u), Offset(x + 1 * u, 2.6 * u + w), _stroke);
    }
    // Barbillons
    _stroke
      ..color = Color.fromRGBO(120, 95, 60, o)
      ..strokeWidth = 0.9 * u;
    final sway = math.sin(time * 5) * 1.5 * u;
    c.drawLine(Offset(40 * u, -2 * u), Offset(36 * u, -9 * u + sway), _stroke);
    c.drawLine(Offset(40 * u, 2 * u), Offset(36 * u, 9 * u + sway), _stroke);

    _eyes(c, u, 18, 5.5, 2, o);

    // Coup de scie : balayage latéral
    if (bite > 0) {
      final open = math.sin(bite * math.pi);
      _stroke
        ..color = Color.fromRGBO(255, 236, 179, 0.8 * open * o)
        ..strokeWidth = 3 * u;
      final r = Rect.fromCircle(center: Offset(24 * u, 0), radius: 40 * u);
      c.drawArc(r, -0.7 + bite * 0.4, 1.4, false, _stroke);
    }
  }

  static void _drawMako(
    Canvas c,
    double length,
    double time,
    double speed,
    double bite,
    double o,
  ) {
    final u = length / 100;
    final wag = math.sin(time * (8 + speed * 7)) * (0.14 + speed * 0.1);
    final back = _a(const Color(0xFF1E3F73), o);
    final side = _a(const Color(0xFF7FB2E5), o);
    final outline = Color.fromRGBO(15, 28, 52, 0.7 * o);

    _sharkTail(c, u, -38 * u, wag, back, outline, lunate: true);
    _pectorals(c, u, 12, 27, 24, back, outline, math.sin(time * 3) * 1.5 * u);

    final body = Path()
      ..moveTo(50 * u, 0)
      ..quadraticBezierTo(44 * u, -7 * u, 26 * u, -11 * u)
      ..cubicTo(6 * u, -13 * u, -24 * u, -8 * u, -40 * u, -2 * u)
      ..lineTo(-40 * u, 2 * u)
      ..cubicTo(-24 * u, 8 * u, 6 * u, 13 * u, 26 * u, 11 * u)
      ..quadraticBezierTo(44 * u, 7 * u, 50 * u, 0)
      ..close();
    _fill.shader = Gradient.linear(
      Offset(0, -12 * u),
      Offset(0, 12 * u),
      [side, back, side],
      const [0, 0.5, 1],
    );
    c.drawPath(body, _fill);
    _fill.shader = null;
    _stroke
      ..color = outline
      ..strokeWidth = 1 * u;
    c.drawPath(body, _stroke);

    // Reflet métallique
    _stroke
      ..color = Color.fromRGBO(200, 230, 255, 0.35 * o)
      ..strokeWidth = 1.4 * u;
    c.drawLine(Offset(30 * u, -3 * u), Offset(-20 * u, -2 * u), _stroke);
    // Carène caudale et aileron dorsal
    _fill.color = Color.fromRGBO(10, 25, 50, o);
    c.drawOval(
      Rect.fromCenter(center: Offset(-34 * u, 0), width: 8 * u, height: 4 * u),
      _fill,
    );
    final dorsal = Path()
      ..moveTo(12 * u, 0)
      ..lineTo(-8 * u, -2.2 * u)
      ..lineTo(-8 * u, 2.2 * u)
      ..close();
    c.drawPath(dorsal, _fill);

    _eyes(c, u, 38, 6, 2.4, o);
    _biteArc(c, u, 52, bite, o);
  }

  static void _drawTiger(
    Canvas c,
    double length,
    double time,
    double speed,
    double bite,
    double o,
  ) {
    final u = length / 100;
    final wag = math.sin(time * (5 + speed * 5)) * (0.18 + speed * 0.12);
    final back = _a(const Color(0xFF5E5646), o);
    final side = _a(const Color(0xFFB3A88F), o);
    final outline = Color.fromRGBO(40, 34, 24, 0.7 * o);

    _sharkTail(c, u, -38 * u, wag, back, outline, size: 1.15);
    _pectorals(c, u, 12, 30, 22, back, outline, math.sin(time * 2.5) * 1.5 * u);

    // Corps trapu, museau très arrondi
    final body = Path()
      ..moveTo(46 * u, 0)
      ..cubicTo(46 * u, -10 * u, 36 * u, -15 * u, 22 * u, -16 * u)
      ..cubicTo(2 * u, -17 * u, -24 * u, -10 * u, -40 * u, -3 * u)
      ..lineTo(-40 * u, 3 * u)
      ..cubicTo(-24 * u, 10 * u, 2 * u, 17 * u, 22 * u, 16 * u)
      ..cubicTo(36 * u, 15 * u, 46 * u, 10 * u, 46 * u, 0)
      ..close();
    _fill.shader = Gradient.linear(
      Offset(0, -16 * u),
      Offset(0, 16 * u),
      [side, back, side],
      const [0, 0.5, 1],
    );
    c.drawPath(body, _fill);
    _fill.shader = null;

    // Rayures de tigre
    c.save();
    c.clipPath(body);
    _stroke
      ..color = Color.fromRGBO(35, 30, 22, 0.55 * o)
      ..strokeWidth = 2.6 * u;
    for (var i = 0; i < 8; i++) {
      final x = (18 - i * 7) * u;
      final p = Path()
        ..moveTo(x, -16 * u)
        ..quadraticBezierTo(x - 3 * u, 0, x + 1 * u, 16 * u);
      c.drawPath(p, _stroke);
    }
    c.restore();

    _stroke
      ..color = outline
      ..strokeWidth = 1 * u;
    c.drawPath(body, _stroke);

    final dorsal = Path()
      ..moveTo(14 * u, 0)
      ..lineTo(-8 * u, -3 * u)
      ..lineTo(-8 * u, 3 * u)
      ..close();
    _fill.color = Color.fromRGBO(35, 30, 22, o);
    c.drawPath(dorsal, _fill);

    _eyes(c, u, 36, 9, 2.4, o);
    _biteArc(c, u, 48, bite, o, radius: 16);
  }

  static void _drawBullShark(
    Canvas c,
    double length,
    double time,
    double seed,
    bool angry,
  ) {
    final u = length / 100;
    final wag = math.sin(time * (angry ? 12 : 7) + seed) * 0.26;
    const back = Color(0xFF4E555C);
    const side = Color(0xFF9AA1A8);
    const outline = Color(0xB3202428);

    _sharkTail(c, u, -38 * u, wag, back, outline);
    _pectorals(c, u, 14, 30, 22, back, outline, 0);

    final body = Path()
      ..moveTo(46 * u, 0)
      ..cubicTo(46 * u, -9 * u, 36 * u, -15 * u, 20 * u, -16 * u)
      ..cubicTo(0, -17 * u, -26 * u, -9 * u, -40 * u, -3 * u)
      ..lineTo(-40 * u, 3 * u)
      ..cubicTo(-26 * u, 9 * u, 0, 17 * u, 20 * u, 16 * u)
      ..cubicTo(36 * u, 15 * u, 46 * u, 9 * u, 46 * u, 0)
      ..close();
    _fill.shader = Gradient.linear(
      Offset(0, -16 * u),
      Offset(0, 16 * u),
      [side, back, side],
      const [0, 0.5, 1],
    );
    c.drawPath(body, _fill);
    _fill.shader = null;
    _stroke
      ..color = outline
      ..strokeWidth = 1 * u;
    c.drawPath(body, _stroke);

    // Cicatrices
    _stroke
      ..color = const Color(0x66E0E0E0)
      ..strokeWidth = 0.8 * u;
    c.drawLine(Offset(10 * u, -8 * u), Offset(2 * u, -4 * u), _stroke);
    c.drawLine(Offset(-6 * u, 6 * u), Offset(-14 * u, 9 * u), _stroke);

    final dorsal = Path()
      ..moveTo(14 * u, 0)
      ..lineTo(-6 * u, -3 * u)
      ..lineTo(-6 * u, 3 * u)
      ..close();
    _fill.color = const Color(0xFF2E3338);
    c.drawPath(dorsal, _fill);

    _drawPredatorEyes(c, Offset(36 * u, 8 * u), 2 * u, angry);
  }
}
