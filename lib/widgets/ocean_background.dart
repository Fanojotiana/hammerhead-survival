import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../game/config/game_config.dart';
import '../game/rendering/creature_renderer.dart';

/// Fond océanique animé (rayons, bulles, bancs de poissons) pour les menus.
class OceanBackground extends StatefulWidget {
  const OceanBackground({super.key, required this.child, this.showFish = true});

  final Widget child;
  final bool showFish;

  @override
  State<OceanBackground> createState() => _OceanBackgroundState();
}

class _OceanBackgroundState extends State<OceanBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _OceanPainter(_controller, showFish: widget.showFish),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _OceanPainter extends CustomPainter {
  _OceanPainter(this.animation, {required this.showFish})
    : super(repaint: animation);

  final Animation<double> animation;
  final bool showFish;

  static final List<(double, double, double, double)> _bubbles = () {
    final r = math.Random(7);
    return List.generate(
      28,
      (_) => (
        r.nextDouble(),
        r.nextDouble(),
        1.5 + r.nextDouble() * 4,
        0.3 + r.nextDouble() * 0.7,
      ),
    );
  }();

  static const _schools = [
    (FishType.sardine, 0.22, 0.9, 1.0, 5),
    (FishType.mackerel, 0.58, 0.6, -1.0, 3),
    (FishType.tuna, 0.8, 0.45, 1.0, 1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * 60;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF145A86),
            OceanTheme.deepBlue,
            OceanTheme.abyssBlack,
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    // Rayons
    final rayPaint = Paint();
    for (var i = 0; i < 5; i++) {
      final x = size.width * (i / 4) - 60 + math.sin(t * 0.3 + i) * 25;
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + 50 + i * 8, 0)
        ..lineTo(x + 200 + i * 20, size.height * 0.85)
        ..lineTo(x + 110, size.height * 0.85)
        ..close();
      rayPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(
            alpha: 0.07 + 0.03 * math.sin(t * 0.7 + i * 2),
          ),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(rect);
      canvas.drawPath(path, rayPaint);
    }

    // Poissons qui traversent
    if (showFish) {
      for (final (type, yFrac, speed, dir, count) in _schools) {
        final span = size.width + 300;
        final baseX = ((t * 40 * speed) % span) - 150;
        final x0 = dir > 0 ? baseX : size.width - baseX;
        for (var k = 0; k < count; k++) {
          final fx = x0 - dir * k * 34 + math.sin(k * 2.1) * 10;
          final fy =
              size.height * yFrac +
              math.sin(t * 1.5 + k) * 8 +
              (k.isEven ? 14 : -10) * (k > 0 ? 1 : 0);
          canvas.save();
          canvas.translate(fx, fy);
          canvas.rotate(dir > 0 ? 0 : math.pi);
          canvas.saveLayer(null, Paint()..color = const Color(0x8C000000));
          CreatureRenderer.drawFish(
            canvas,
            type,
            type == FishType.tuna ? 60 : 32,
            t,
            k.toDouble(),
          );
          canvas.restore();
          canvas.restore();
        }
      }
    }

    // Bulles
    final bubblePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final (bx, by, r, speed) in _bubbles) {
      final y =
          size.height -
          ((by * size.height + t * 30 * speed) % (size.height + 40));
      final x = bx * size.width + math.sin(t * 1.2 + by * 10) * 8;
      bubblePaint.color = Colors.white.withValues(alpha: 0.12 + 0.2 * speed);
      canvas.drawCircle(Offset(x, y), r, bubblePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _OceanPainter oldDelegate) => false;
}

/// Requin-marteau animé pour les menus.
class AnimatedHammerhead extends StatefulWidget {
  const AnimatedHammerhead({super.key, this.size = 160});

  final double size;

  @override
  State<AnimatedHammerhead> createState() => _AnimatedHammerheadState();
}

class _AnimatedHammerheadState extends State<AnimatedHammerhead>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size * 1.05,
      child: CustomPaint(painter: _HammerheadPainter(_controller)),
    );
  }
}

class _HammerheadPainter extends CustomPainter {
  _HammerheadPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * 30;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2 + math.sin(t * 1.4) * 4);
    // Le requin nage vers le haut, légèrement ondulant
    canvas.rotate(-math.pi / 2 + math.sin(t * 0.9) * 0.08);
    CreatureRenderer.drawShadow(canvas, size.width * 0.75, size.width * 0.3);
    CreatureRenderer.drawHammerhead(
      canvas,
      length: size.width * 0.85,
      time: t,
      swimSpeed: 0.6,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HammerheadPainter oldDelegate) => false;
}
