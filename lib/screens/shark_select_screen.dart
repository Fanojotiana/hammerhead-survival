import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/navigation.dart';
import '../app/theme.dart';
import '../game/config/shark_species.dart';
import '../game/rendering/creature_renderer.dart';
import '../services/storage_service.dart';
import '../widgets/game_button.dart';
import '../widgets/ocean_background.dart';

/// Écran de choix du requin avant la partie.
class SharkSelectScreen extends StatefulWidget {
  const SharkSelectScreen({super.key});

  @override
  State<SharkSelectScreen> createState() => _SharkSelectScreenState();
}

class _SharkSelectScreenState extends State<SharkSelectScreen> {
  final StorageService _storage = StorageService();
  SharkSpecies _selected = SharkSpecies.hammerhead;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _storage.initialize();
    if (!mounted) return;
    setState(
      () => _selected = SharkSpecies.fromName(_storage.getSelectedShark()),
    );
  }

  void _select(SharkSpecies s) {
    setState(() => _selected = s);
    _storage.setSelectedShark(s.name);
  }

  void _play() => AppNavigation.replaceWithGameScreen(context, _selected);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackground(
        showFish: false,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > c.maxHeight;
              final header = Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: OceanTheme.foamWhite,
                    tooltip: 'Retour',
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text(
                      'CHOISISSEZ VOTRE REQUIN',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: OceanTheme.foamWhite,
                      ),
                    ),
                  ),
                ],
              );

              final preview = _Preview(species: _selected);
              final panel = _DetailsPanel(
                selected: _selected,
                onSelect: _select,
                onPlay: _play,
              );

              if (wide) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
                  child: Column(
                    children: [
                      header,
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(child: preview),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: math.min(400, c.maxWidth * 0.5),
                              child: SingleChildScrollView(child: panel),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 16),
                child: Column(
                  children: [
                    header,
                    SizedBox(height: 240, child: preview),
                    panel,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.species});

  final SharkSpecies species;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(-0.15, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: SwimmingShark(
              key: ValueKey(species),
              species: species,
              scale: 2.2,
            ),
          ),
        ),
        Text(
          species.label.toUpperCase(),
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: OceanTheme.foamWhite,
          ),
        ),
        Text(
          species.tagline,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: species.color.withValues(alpha: 1),
          ),
        ),
      ],
    );
  }
}

class _DetailsPanel extends StatelessWidget {
  const _DetailsPanel({
    required this.selected,
    required this.onSelect,
    required this.onPlay,
  });

  final SharkSpecies selected;
  final ValueChanged<SharkSpecies> onSelect;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: OceanTheme.abyssBlack.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: OceanTheme.lagoonBlue.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (final s in SharkSpecies.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _SpeciesTile(
                      species: s,
                      selected: s == selected,
                      onTap: () => onSelect(s),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _StatLine('Vitesse', selected.speedRating, OceanTheme.lagoonBlue),
          _StatLine(
            'Résistance',
            selected.toughnessRating,
            OceanTheme.coralRed,
          ),
          _StatLine(
            'Endurance',
            selected.enduranceRating,
            OceanTheme.sunnyYellow,
          ),
          _StatLine('Morsure', selected.biteRating, const Color(0xFFFFB74D)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: selected.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.auto_awesome,
                  color: OceanTheme.sunnyYellow,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${selected.ability} : ',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        TextSpan(text: selected.abilityText),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      color: OceanTheme.foamWhite.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GameButton(
            label: 'NAGER !',
            icon: Icons.play_arrow_rounded,
            isFullWidth: true,
            height: 52,
            onPressed: onPlay,
          ),
        ],
      ),
    );
  }
}

class _SpeciesTile extends StatelessWidget {
  const _SpeciesTile({
    required this.species,
    required this.selected,
    required this.onTap,
  });

  final SharkSpecies species;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: species.label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 64,
          decoration: BoxDecoration(
            color: selected
                ? species.color.withValues(alpha: 0.3)
                : OceanTheme.midBlue.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? OceanTheme.sunnyYellow : Colors.transparent,
              width: 2,
            ),
          ),
          child: CustomPaint(painter: _ThumbPainter(species)),
        ),
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.species);
  final SharkSpecies species;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width * 0.9) / (species.length * 1.25);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.rotate(-0.35);
    CreatureRenderer.drawPlayerShark(canvas, species, time: 0.3, swimSpeed: 0);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ThumbPainter old) => old.species != species;
}

class _StatLine extends StatelessWidget {
  const _StatLine(this.label, this.value, this.color);

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 86,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: OceanTheme.foamWhite.withValues(alpha: 0.8),
              ),
            ),
          ),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: value),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: v,
                  minHeight: 8,
                  backgroundColor: OceanTheme.abyssBlack.withValues(alpha: 0.6),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Requin animé nageant sur place (aperçu).
class SwimmingShark extends StatefulWidget {
  const SwimmingShark({super.key, required this.species, this.scale = 1.5});

  final SharkSpecies species;
  final double scale;

  @override
  State<SwimmingShark> createState() => _SwimmingSharkState();
}

class _SwimmingSharkState extends State<SwimmingShark>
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
    return CustomPaint(
      painter: _SwimPainter(_controller, widget.species, widget.scale),
      size: Size.infinite,
    );
  }
}

class _SwimPainter extends CustomPainter {
  _SwimPainter(this.animation, this.species, this.scale)
    : super(repaint: animation);

  final Animation<double> animation;
  final SharkSpecies species;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * 30;
    // Échelle adaptée à la place disponible
    final fit = math.min(
      scale,
      math.min(
        size.width / (species.length * 1.35),
        size.height / (species.length * 0.75),
      ),
    );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2 + math.sin(t * 1.3) * 5);
    canvas.scale(fit);
    canvas.rotate(math.sin(t * 0.8) * 0.06);
    CreatureRenderer.drawShadow(
      canvas,
      species.length * 0.95,
      species.length * 0.4,
    );
    CreatureRenderer.drawPlayerShark(canvas, species, time: t, swimSpeed: 0.7);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SwimPainter old) => old.species != species;
}
