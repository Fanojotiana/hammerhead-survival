import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Bouton d'action de jeu circulaire, réactif au premier contact
/// (pas de délai de reconnaissance de geste) et compatible multi-touch.
class ActionButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final VoidCallback? onReleased;
  final bool enabled;
  final double size;
  final Color backgroundColor;
  final Color iconColor;
  final Color disabledColor;
  final String? semanticLabel;
  final String? label;

  /// Progression d'un cooldown (0 = prêt, 1 = vient d'être utilisé).
  final double cooldown;

  /// Remplissage d'une jauge autour du bouton (0..1), ou null.
  final double? gauge;

  const ActionButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.onReleased,
    this.enabled = true,
    this.size = 64,
    this.backgroundColor = OceanTheme.lagoonBlue,
    this.iconColor = OceanTheme.foamWhite,
    this.disabledColor = OceanTheme.lightBlue,
    this.semanticLabel,
    this.label,
    this.cooldown = 0,
    this.gauge,
  });

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  int? _pointer;

  bool get _isPressed => _pointer != null;

  void _down(PointerDownEvent e) {
    if (_pointer != null) return;
    setState(() => _pointer = e.pointer);
    if (widget.enabled) widget.onPressed?.call();
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    setState(() => _pointer = null);
    widget.onReleased?.call();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.enabled
        ? widget.backgroundColor
        : widget.disabledColor;
    return Semantics(
      label: widget.semanticLabel,
      button: true,
      enabled: widget.enabled,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: AnimatedScale(
          scale: _isPressed ? 0.9 : 1,
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          child: SizedBox(
            width: widget.size + 12,
            height: widget.size + 12,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.gauge != null)
                  CustomPaint(
                    size: Size.square(widget.size + 12),
                    painter: _RingPainter(
                      value: widget.gauge!.clamp(0.0, 1.0),
                      color: widget.backgroundColor,
                    ),
                  ),
                Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(
                          color,
                          Colors.white,
                          _isPressed ? 0.05 : 0.2,
                        )!,
                        Color.lerp(color, Colors.black, 0.25)!,
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: widget.enabled ? 0.5 : 0.15,
                      ),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(
                          alpha: widget.enabled ? 0.45 : 0.1,
                        ),
                        blurRadius: _isPressed ? 6 : 14,
                        spreadRadius: _isPressed ? 0 : 1,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        widget.icon,
                        size:
                            widget.size * (widget.label != null ? 0.38 : 0.48),
                        color: widget.enabled
                            ? widget.iconColor
                            : OceanTheme.foamWhite.withValues(alpha: 0.45),
                      ),
                      if (widget.label != null)
                        Text(
                          widget.label!,
                          style: TextStyle(
                            fontSize: widget.size * 0.14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: widget.enabled
                                ? widget.iconColor
                                : OceanTheme.foamWhite.withValues(alpha: 0.45),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.cooldown > 0)
                  IgnorePointer(
                    child: CustomPaint(
                      size: Size.square(widget.size),
                      painter: _CooldownPainter(widget.cooldown),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CooldownPainter extends CustomPainter {
  _CooldownPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      true,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant _CooldownPainter old) => old.value != value;
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color});
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2);
    final bg = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawArc(rect, 0, math.pi * 2, false, bg);
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, fg);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.color != color;
}

/// Bouton « Mordre ».
class BiteButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool enabled;
  final double cooldown;

  const BiteButton({
    super.key,
    this.onPressed,
    this.enabled = true,
    this.cooldown = 0,
  });

  @override
  Widget build(BuildContext context) => ActionButton(
    icon: Icons.restaurant,
    label: 'MORDRE',
    onPressed: onPressed,
    enabled: enabled,
    cooldown: cooldown,
    size: 84,
    backgroundColor: OceanTheme.coralRed,
    semanticLabel: 'Mordre',
  );
}

/// Bouton « Sprint » (maintenir appuyé).
class SprintButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final VoidCallback? onReleased;
  final bool enabled;
  final bool isActive;
  final double energy;

  const SprintButton({
    super.key,
    this.onPressed,
    this.onReleased,
    this.enabled = true,
    this.isActive = false,
    this.energy = 1,
  });

  @override
  Widget build(BuildContext context) => ActionButton(
    icon: Icons.flash_on,
    label: 'SPRINT',
    onPressed: onPressed,
    onReleased: onReleased,
    enabled: enabled,
    size: 64,
    gauge: energy,
    backgroundColor: isActive ? OceanTheme.sunnyDark : OceanTheme.lagoonBlue,
    iconColor: isActive ? OceanTheme.abyssBlack : OceanTheme.foamWhite,
    semanticLabel: 'Sprint (maintenir)',
  );
}
