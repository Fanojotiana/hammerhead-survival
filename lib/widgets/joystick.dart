import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Direction analogique : longueur entre 0 et 1.
typedef JoystickCallback = void Function(Offset direction);

/// Joystick virtuel analogique, multi-touch (suit un seul doigt).
class Joystick extends StatefulWidget {
  final JoystickCallback onDirectionChanged;
  final double size;
  final double knobSize;
  final double deadZone;
  final Color baseColor;
  final Color knobColor;
  final bool sprintActive;

  const Joystick({
    super.key,
    required this.onDirectionChanged,
    this.size = 140,
    this.knobSize = 56,
    this.deadZone = 0.12,
    this.baseColor = const Color(0x3329B6F6),
    this.knobColor = const Color(0xCC29B6F6),
    this.sprintActive = false,
  });

  @override
  State<Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<Joystick> {
  Offset _knobOffset = Offset.zero;
  int? _pointer;

  double get _radius => (widget.size - widget.knobSize) / 2;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Joystick de déplacement',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (_pointer != null) return;
          _pointer = e.pointer;
          _updateKnob(e.localPosition);
        },
        onPointerMove: (e) {
          if (e.pointer == _pointer) _updateKnob(e.localPosition);
        },
        onPointerUp: (e) {
          if (e.pointer == _pointer) _resetKnob();
        },
        onPointerCancel: (e) {
          if (e.pointer == _pointer) _resetKnob();
        },
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _JoystickPainter(
              knobOffset: _knobOffset,
              knobSize: widget.knobSize,
              baseColor: widget.baseColor,
              knobColor: widget.sprintActive
                  ? OceanTheme.sunnyYellow
                  : widget.knobColor,
              isActive: _pointer != null || widget.sprintActive,
            ),
          ),
        ),
      ),
    );
  }

  void _updateKnob(Offset localPosition) {
    final center = Offset(widget.size / 2, widget.size / 2);
    var delta = localPosition - center;
    final distance = delta.distance;
    if (distance > _radius) delta = delta / distance * _radius;

    final magnitude = delta.distance / _radius;
    Offset direction;
    if (magnitude <= widget.deadZone) {
      direction = Offset.zero;
    } else {
      // Remap de la zone morte vers 0..1 pour un contrôle progressif
      final scaled = ((magnitude - widget.deadZone) / (1 - widget.deadZone))
          .clamp(0.0, 1.0);
      direction = delta / delta.distance * math.max(scaled, 0.35);
    }

    setState(() => _knobOffset = delta);
    widget.onDirectionChanged(direction);
  }

  void _resetKnob() {
    setState(() {
      _knobOffset = Offset.zero;
      _pointer = null;
    });
    widget.onDirectionChanged(Offset.zero);
  }
}

class _JoystickPainter extends CustomPainter {
  final Offset knobOffset;
  final double knobSize;
  final Color baseColor;
  final Color knobColor;
  final bool isActive;

  _JoystickPainter({
    required this.knobOffset,
    required this.knobSize,
    required this.baseColor,
    required this.knobColor,
    required this.isActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width - knobSize) / 2 + knobSize * 0.25;
    final knobRadius = knobSize / 2;

    // Base
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [baseColor.withValues(alpha: 0.05), baseColor],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Anneau extérieur
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = knobColor.withValues(alpha: isActive ? 0.6 : 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Indicateurs directionnels
    final hintPaint = Paint()
      ..color = OceanTheme.foamWhite.withValues(alpha: isActive ? 0.35 : 0.2)
      ..style = PaintingStyle.fill;
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final tip = center + Offset.fromDirection(a, radius - 6);
      final path = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(
          (center + Offset.fromDirection(a - 0.12, radius - 16)).dx,
          (center + Offset.fromDirection(a - 0.12, radius - 16)).dy,
        )
        ..lineTo(
          (center + Offset.fromDirection(a + 0.12, radius - 16)).dx,
          (center + Offset.fromDirection(a + 0.12, radius - 16)).dy,
        )
        ..close();
      canvas.drawPath(path, hintPaint);
    }

    final knobCenter = center + knobOffset;

    // Ombre
    canvas.drawCircle(
      knobCenter + const Offset(0, 3),
      knobRadius,
      Paint()
        ..color = OceanTheme.abyssBlack.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Manche
    canvas.drawCircle(
      knobCenter,
      knobRadius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [Color.lerp(knobColor, Colors.white, 0.35)!, knobColor],
        ).createShader(Rect.fromCircle(center: knobCenter, radius: knobRadius)),
    );
    canvas.drawCircle(
      knobCenter,
      knobRadius,
      Paint()
        ..color = OceanTheme.foamWhite.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _JoystickPainter old) =>
      old.knobOffset != knobOffset ||
      old.isActive != isActive ||
      old.knobColor != knobColor;
}
