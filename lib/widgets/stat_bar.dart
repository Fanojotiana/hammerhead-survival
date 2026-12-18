import 'package:flutter/material.dart';

import '../app/theme.dart';

class StatBar extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color primaryColor;
  final Color criticalColor;
  final double value; // 0.0 - 1.0
  final double criticalThreshold;
  final double height;
  final bool showValue;
  final double width;
  final double borderRadius;

  const StatBar({
    super.key,
    required this.label,
    required this.icon,
    required this.primaryColor,
    required this.criticalColor,
    required this.value,
    this.criticalThreshold = 0.25,
    this.height = 8,
    this.showValue = true,
    this.width = 130,
    this.borderRadius = 4,
  });

  @override
  Widget build(BuildContext context) {
    final isCritical = value <= criticalThreshold;
    final displayColor = isCritical ? criticalColor : primaryColor;
    final clampedValue = value.clamp(0.0, 1.0);

    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: displayColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: displayColor,
                  letterSpacing: 0.5,
                ),
              ),
              if (showValue) ...[
                const Spacer(),
                Text(
                  '${(clampedValue * 100).round()}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: displayColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Container(
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              color: OceanTheme.abyssBlack.withValues(alpha: 0.5),
              border: Border.all(
                color: displayColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: Stack(
                children: [
                  // Fond
                  Container(color: displayColor.withValues(alpha: 0.1)),
                  // Barre de progression
                  FractionallySizedBox(
                    widthFactor: clampedValue,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            displayColor,
                            displayColor.withValues(alpha: 0.7),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(borderRadius),
                      ),
                    ),
                  ),
                  // Effet pulse si critique
                  if (isCritical) _PulseEffect(color: displayColor),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseEffect extends StatefulWidget {
  final Color color;
  const _PulseEffect({required this.color});

  @override
  State<_PulseEffect> createState() => _PulseEffectState();
}

class _PulseEffectState extends State<_PulseEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0.3,
      end: 0.6,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, _) =>
          Container(color: widget.color.withValues(alpha: _animation.value)),
    );
  }
}

// Barres spécifiques pour le HUD
class HealthBar extends StatelessWidget {
  final double value;
  final double width;

  const HealthBar({super.key, required this.value, this.width = 120});

  @override
  Widget build(BuildContext context) => StatBar(
    label: 'VIE',
    icon: Icons.favorite,
    primaryColor: OceanTheme.coralRed,
    criticalColor: OceanTheme.coralDark,
    value: value,
    width: width,
  );
}

class HungerBar extends StatelessWidget {
  final double value;
  final double width;

  const HungerBar({super.key, required this.value, this.width = 120});

  @override
  Widget build(BuildContext context) => StatBar(
    label: 'FAIM',
    icon: Icons.set_meal,
    primaryColor: OceanTheme.sunnyYellow,
    criticalColor: OceanTheme.sunnyDark,
    value: value,
    width: width,
  );
}

class EnergyBar extends StatelessWidget {
  final double value;
  final double width;

  const EnergyBar({super.key, required this.value, this.width = 120});

  @override
  Widget build(BuildContext context) => StatBar(
    label: 'NRJ',
    icon: Icons.flash_on,
    primaryColor: OceanTheme.lagoonBlue,
    criticalColor: OceanTheme.lagoonDark,
    value: value,
    width: width,
  );
}
