import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/game_config.dart';
import '../config/shark_species.dart';
import '../hammerhead_world.dart';
import 'creature_renderer.dart';

/// Peint une frame complète du monde.
class GamePainter extends CustomPainter {
  GamePainter(this.world) : super(repaint: world);

  final HammerheadWorld world;

  static final List<Offset> _farPlankton = _generatePoints(70, 1);
  static final List<Offset> _nearPlankton = _generatePoints(40, 2);
  static const double _tile = 600;

  static List<Offset> _generatePoints(int n, int seed) {
    final r = math.Random(seed);
    return List.generate(
      n,
      (_) => Offset(r.nextDouble() * _tile, r.nextDouble() * _tile),
    );
  }

  final Paint _paint = Paint()..isAntiAlias = true;
  final Paint _stroke = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    world.setViewport(size);
    final cam = world.camera;
    final t = world.time;
    final depth = ((cam.dy + size.height / 2) / world.worldHeight).clamp(
      0.0,
      1.0,
    );

    _drawBackground(canvas, size, depth, t, cam);

    canvas.save();
    final shake = world.shake;
    final shakeOffset = shake > 0
        ? Offset(math.sin(t * 90) * shake * 0.6, math.cos(t * 77) * shake * 0.6)
        : Offset.zero;
    canvas.translate(-cam.dx + shakeOffset.dx, -cam.dy + shakeOffset.dy);

    _drawSurface(canvas, size, cam, t);
    _drawSeabed(canvas, size, cam, t);
    _drawEntities(canvas, size, t);
    _drawParticles(canvas);
    _drawTexts(canvas);

    canvas.restore();

    _drawOffscreenIndicators(canvas, size);
    if (world.species == SharkSpecies.hammerhead && !world.isOver) {
      _drawElectroSense(canvas, size, t);
    }
    _drawScreenEffects(canvas, size, t);
  }

  // ---------------------------------------------------------------------------
  // Fond
  // ---------------------------------------------------------------------------

  void _drawBackground(
    Canvas canvas,
    Size size,
    double depth,
    double t,
    Offset cam,
  ) {
    final top = Color.lerp(
      const Color(0xFF1C6EA4),
      const Color(0xFF06213A),
      depth,
    )!;
    final bottom = Color.lerp(
      const Color(0xFF0B3D63),
      const Color(0xFF010A16),
      depth,
    )!;
    _paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, bottom],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, _paint);
    _paint.shader = null;

    // Rayons de lumière (s'estompent en profondeur)
    final rayAlpha = (0.09 * (1 - depth * 1.4)).clamp(0.0, 0.09);
    if (rayAlpha > 0.005) {
      for (var i = 0; i < 6; i++) {
        final baseX = ((i * 190 - cam.dx * 0.15) % (size.width + 300)) - 150;
        final sway = math.sin(t * 0.4 + i * 1.3) * 30;
        final w = 40.0 + (i % 3) * 25;
        final path = Path()
          ..moveTo(baseX + sway, 0)
          ..lineTo(baseX + sway + w, 0)
          ..lineTo(baseX + sway + w * 2.6 + 120, size.height)
          ..lineTo(baseX + sway + 120, size.height)
          ..close();
        _paint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(
              alpha: rayAlpha * (0.6 + 0.4 * math.sin(t + i)),
            ),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size);
        canvas.drawPath(path, _paint);
      }
      _paint.shader = null;
    }

    // Plancton en parallaxe
    _drawPlankton(canvas, size, cam * 0.35, _farPlankton, 1.2, 0.25, t);
    _drawPlankton(canvas, size, cam * 0.7, _nearPlankton, 2.0, 0.35, t);
  }

  void _drawPlankton(
    Canvas canvas,
    Size size,
    Offset offset,
    List<Offset> points,
    double radius,
    double alpha,
    double t,
  ) {
    _paint.color = Color.fromRGBO(200, 235, 255, alpha);
    final ox = -(offset.dx % _tile);
    final oy = -(offset.dy % _tile);
    for (var tx = ox; tx < size.width; tx += _tile) {
      for (var ty = oy; ty < size.height; ty += _tile) {
        for (var i = 0; i < points.length; i++) {
          final p = points[i];
          final drift = Offset(
            math.sin(t * 0.5 + i) * 4,
            math.cos(t * 0.4 + i) * 4,
          );
          canvas.drawCircle(
            Offset(tx + p.dx, ty + p.dy) + drift,
            radius,
            _paint,
          );
        }
      }
    }
  }

  void _drawSurface(Canvas canvas, Size size, Offset cam, double t) {
    if (cam.dy > 120) return;
    final left = cam.dx - 20;
    final right = cam.dx + size.width + 20;
    final path = Path()..moveTo(left, -200);
    for (var x = left; x <= right; x += 16) {
      path.lineTo(
        x,
        math.sin(x * 0.03 + t * 2) * 5 + math.sin(x * 0.011 - t) * 6,
      );
    }
    path
      ..lineTo(right, -200)
      ..close();
    _paint.color = const Color(0x5581D4FA);
    canvas.drawPath(path, _paint);

    _stroke
      ..color = const Color(0x99E1F5FE)
      ..strokeWidth = 2.5;
    final line = Path();
    var first = true;
    for (var x = left; x <= right; x += 16) {
      final y = math.sin(x * 0.03 + t * 2) * 5 + math.sin(x * 0.011 - t) * 6;
      if (first) {
        line.moveTo(x, y);
        first = false;
      } else {
        line.lineTo(x, y);
      }
    }
    canvas.drawPath(line, _stroke);
  }

  void _drawSeabed(Canvas canvas, Size size, Offset cam, double t) {
    final seabedTop = world.worldHeight - HammerheadWorld.seabedHeight - 40;
    if (cam.dy + size.height < seabedTop) return;

    final left = math.max(0.0, cam.dx - 60);
    final right = math.min(world.worldWidth, cam.dx + size.width + 60);

    // Algues (derrière le sable)
    for (final w in world.seaweeds) {
      if (w.x < left - 40 || w.x > right + 40) continue;
      final baseY = world.seabedY(w.x) + 6;
      final sway = math.sin(t * 1.2 + w.phase) * 14;
      final path = Path()
        ..moveTo(w.x, baseY)
        ..quadraticBezierTo(
          w.x + sway * 0.4 - 12,
          baseY - w.height * 0.5,
          w.x + sway,
          baseY - w.height,
        );
      _stroke
        ..color = w.color
        ..strokeWidth = 7;
      canvas.drawPath(path, _stroke);
      _stroke
        ..color = w.color.withValues(alpha: 0.6)
        ..strokeWidth = 4;
      final path2 = Path()
        ..moveTo(w.x + 8, baseY)
        ..quadraticBezierTo(
          w.x + 14 - sway * 0.3,
          baseY - w.height * 0.35,
          w.x + 8 - sway * 0.6,
          baseY - w.height * 0.7,
        );
      canvas.drawPath(path2, _stroke);
    }

    // Sable
    final sand = Path()..moveTo(left, world.worldHeight + 200);
    for (var x = left; x <= right; x += 20) {
      sand.lineTo(x, world.seabedY(x));
    }
    sand
      ..lineTo(right, world.worldHeight + 200)
      ..close();
    _paint.shader =
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFFC2A878),
            Color(0xFF8A7350),
            Color(0xFF4E3F2B),
          ],
        ).createShader(
          Rect.fromLTRB(left, seabedTop, right, world.worldHeight + 50),
        );
    canvas.drawPath(sand, _paint);
    _paint.shader = null;

    // Rochers
    for (final r in world.rocks) {
      if (r.center.dx < left - 80 || r.center.dx > right + 80) continue;
      _paint.color = r.color;
      canvas.drawOval(
        Rect.fromCenter(center: r.center, width: r.rx * 2, height: r.ry * 2),
        _paint,
      );
      _paint.color = Colors.white.withValues(alpha: 0.08);
      canvas.drawOval(
        Rect.fromCenter(
          center: r.center + Offset(-r.rx * 0.25, -r.ry * 0.35),
          width: r.rx,
          height: r.ry * 0.6,
        ),
        _paint,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Entités
  // ---------------------------------------------------------------------------

  bool _visible(Offset p, double margin, Size size) {
    final cam = world.camera;
    return p.dx > cam.dx - margin &&
        p.dx < cam.dx + size.width + margin &&
        p.dy > cam.dy - margin &&
        p.dy < cam.dy + size.height + margin;
  }

  void _drawEntities(Canvas canvas, Size size, double t) {
    // Pièges et méduses en dessous
    for (final p in world.predators) {
      if (p.isChaser || !_visible(p.position, p.length, size)) continue;
      canvas.save();
      canvas.translate(p.position.dx, p.position.dy);
      if (p.type == PredatorType.fishingNet) canvas.rotate(p.heading);
      CreatureRenderer.drawPredator(canvas, p.type, p.length, t, p.seed);
      canvas.restore();
    }

    for (final f in world.fishes) {
      if (!_visible(f.position, f.length, size)) continue;
      canvas.save();
      canvas.translate(f.position.dx, f.position.dy);
      canvas.rotate(f.heading);
      CreatureRenderer.drawShadow(canvas, f.length * 0.8, f.length * 0.3);
      CreatureRenderer.drawFish(canvas, f.type, f.length, t, f.seed);
      canvas.restore();
    }

    _drawPlayer(canvas, t);

    for (final p in world.predators) {
      if (!p.isChaser || !_visible(p.position, p.length, size)) continue;
      canvas.save();
      canvas.translate(p.position.dx, p.position.dy);
      canvas.rotate(p.heading);
      CreatureRenderer.drawShadow(canvas, p.length * 0.85, p.length * 0.28);
      CreatureRenderer.drawPredator(
        canvas,
        p.type,
        p.length,
        t,
        p.seed,
        angry: p.isChasing,
      );
      canvas.restore();
    }
  }

  void _drawPlayer(Canvas canvas, double t) {
    final stats = world.stats;
    final over = world.state == GameState.gameOver;
    var opacity = 1.0;
    if (stats.isInvincible) {
      opacity = (math.sin(t * 40) > 0) ? 0.45 : 1.0;
    }
    if (over) opacity = 0.6;

    canvas.save();
    canvas.translate(world.playerPosition.dx, world.playerPosition.dy);
    canvas.rotate(world.playerHeading);

    if (stats.isSprinting) {
      _paint
        ..color = const Color(0x40FDD835)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 100, height: 50),
        _paint,
      );
      _paint.maskFilter = null;
    }
    if (world.eatFlash > 0) {
      _paint
        ..color = Color.fromRGBO(255, 255, 255, 0.25 * world.eatFlash)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawCircle(const Offset(30, 0), 40, _paint);
      _paint.maskFilter = null;
    }

    final species = world.species;
    CreatureRenderer.drawShadow(
      canvas,
      species.length * 0.95,
      species.length * 0.4,
    );
    final speed = (world.playerVelocity.distance / GameConfig.playerSpeed)
        .clamp(0.0, 2.0);
    CreatureRenderer.drawPlayerShark(
      canvas,
      species,
      time: t,
      swimSpeed: over ? 0 : speed,
      bite: world.biteAnimation,
      opacity: opacity,
      sprinting: stats.isSprinting,
    );
    canvas.restore();
  }

  void _drawParticles(Canvas canvas) {
    for (final p in world.particles) {
      final alpha = (1 - p.progress).clamp(0.0, 1.0);
      switch (p.kind) {
        case ParticleKind.bubble:
          _stroke
            ..color = p.color.withValues(alpha: p.color.a * alpha)
            ..strokeWidth = 1.2;
          canvas.drawCircle(p.position, p.size, _stroke);
        case ParticleKind.spark:
          _paint.color = p.color.withValues(alpha: alpha);
          canvas.drawCircle(
            p.position,
            p.size * (1 - p.progress * 0.5),
            _paint,
          );
        case ParticleKind.blood:
          _paint.color = p.color.withValues(alpha: p.color.a * alpha * 0.8);
          canvas.drawCircle(p.position, p.size * (1 + p.progress * 2), _paint);
        case ParticleKind.ring:
          _stroke
            ..color = p.color.withValues(alpha: alpha * 0.8)
            ..strokeWidth = 3 * (1 - p.progress) + 0.5;
          canvas.drawCircle(p.position, p.size * (0.3 + p.progress), _stroke);
      }
    }
  }

  void _drawTexts(Canvas canvas) {
    for (final txt in world.texts) {
      final alpha = (1 - txt.progress * txt.progress).clamp(0.0, 1.0);
      final scale = txt.progress < 0.15 ? 0.6 + txt.progress / 0.15 * 0.4 : 1.0;
      final tp = TextPainter(
        text: TextSpan(
          text: txt.text,
          style: TextStyle(
            color: txt.color.withValues(alpha: alpha),
            fontSize: txt.fontSize * scale,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.6 * alpha),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, txt.position - Offset(tp.width / 2, tp.height / 2));
      tp.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Effets écran
  // ---------------------------------------------------------------------------

  void _drawOffscreenIndicators(Canvas canvas, Size size) {
    final cam = world.camera;
    final center = Offset(size.width / 2, size.height / 2);
    const margin = 28.0;
    for (final p in world.predators) {
      if (!p.isChaser) continue;
      final screen = p.position - cam;
      if (screen.dx > 0 &&
          screen.dx < size.width &&
          screen.dy > 0 &&
          screen.dy < size.height) {
        continue;
      }
      final dist = (p.position - world.playerPosition).distance;
      if (dist > 900) continue;

      final dir = screen - center;
      final angle = dir.direction;
      final sx =
          (size.width / 2 - margin) /
          dir.dx.abs().clamp(0.001, double.infinity);
      final sy =
          (size.height / 2 - margin) /
          dir.dy.abs().clamp(0.001, double.infinity);
      final pos = center + dir * math.min(sx, sy);

      final urgency = (1 - dist / 900).clamp(0.2, 1.0);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle);
      final arrow = Path()
        ..moveTo(14, 0)
        ..lineTo(-8, -11)
        ..lineTo(-3, 0)
        ..lineTo(-8, 11)
        ..close();
      final color = p.type == PredatorType.orca
          ? const Color(0xFFFF9100)
          : const Color(0xFFFF1744);
      _paint.color = color.withValues(alpha: 0.35 + 0.6 * urgency);
      canvas.drawPath(arrow, _paint);
      canvas.restore();
    }
  }

  /// Électro-sens du requin-marteau : flèches vers les poissons dorés et,
  /// quand il a faim, vers le poisson le plus proche hors de l'écran.
  void _drawElectroSense(Canvas canvas, Size size, double t) {
    final cam = world.camera;
    final player = world.playerPosition;
    final hungry = world.stats.hunger < GameConfig.maxHunger * 0.5;
    final center = Offset(size.width / 2, size.height / 2);

    Fish? nearest;
    var nearestDist = double.infinity;
    final targets = <(Fish, Color)>[];
    for (final f in world.fishes) {
      final screen = f.position - cam;
      final visible =
          screen.dx > 0 &&
          screen.dx < size.width &&
          screen.dy > 0 &&
          screen.dy < size.height;
      if (visible) continue;
      final d = (f.position - player).distance;
      if (f.type == FishType.goldenFish && d < 1400) {
        targets.add((f, const Color(0xFFFFD54F)));
      } else if (d < nearestDist) {
        nearestDist = d;
        nearest = f;
      }
    }
    if (hungry && nearest != null && nearestDist < 1000) {
      targets.add((nearest, const Color(0xFF80DEEA)));
    }

    final pulse = 0.6 + 0.4 * math.sin(t * 4);
    for (final (f, color) in targets) {
      final dir = (f.position - cam) - center;
      final sx =
          (size.width / 2 - 46) / dir.dx.abs().clamp(0.001, double.infinity);
      final sy =
          (size.height / 2 - 46) / dir.dy.abs().clamp(0.001, double.infinity);
      final pos = center + dir * math.min(sx, sy);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      _paint
        ..color = color.withValues(alpha: 0.25 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(Offset.zero, 14, _paint);
      _paint.maskFilter = null;
      canvas.rotate(dir.direction);
      _stroke
        ..color = color.withValues(alpha: 0.85)
        ..strokeWidth = 2.5;
      canvas.drawCircle(Offset.zero, 9, _stroke);
      final chevron = Path()
        ..moveTo(15, 0)
        ..lineTo(8, -5)
        ..lineTo(8, 5)
        ..close();
      _paint.color = color.withValues(alpha: 0.9);
      canvas.drawPath(chevron, _paint);
      canvas.restore();
    }
  }

  void _drawScreenEffects(Canvas canvas, Size size, double t) {
    final rect = Offset.zero & size;

    // Vignette permanente
    _paint.shader = RadialGradient(
      radius: 0.95,
      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
      stops: const [0.6, 1.0],
    ).createShader(rect);
    canvas.drawRect(rect, _paint);

    // Santé basse : pulsation rouge
    final health = world.stats.health / GameConfig.maxHealth;
    if (health < 0.3 && !world.isOver) {
      final pulse = (math.sin(t * 5) + 1) / 2;
      final strength = (0.3 - health) / 0.3;
      _paint.shader = RadialGradient(
        radius: 0.9,
        colors: [
          Colors.transparent,
          const Color(0xFFB71C1C)
              .withValues(alpha: (0.2 + 0.25 * pulse) * (0.4 + 0.6 * strength)),
        ],
        stops: const [0.55, 1.0],
      ).createShader(rect);
      canvas.drawRect(rect, _paint);
    }
    _paint.shader = null;

    if (world.hitFlash > 0) {
      _paint.color = const Color(0xFFE53935)
          .withValues(alpha: 0.28 * world.hitFlash);
      canvas.drawRect(rect, _paint);
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) =>
      oldDelegate.world != world;
}
