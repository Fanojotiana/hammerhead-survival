import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../game/config/game_config.dart';
import '../widgets/game_button.dart';

class GameOverScreen extends StatelessWidget {
  final bool isVictory;
  final int score;
  final int highScore;
  final GameResultCause cause;
  final double survivalTime;
  final int fishEaten;
  final int predatorsAvoided;
  final String? speciesName;
  final VoidCallback onRetry;
  final VoidCallback onMenu;
  final VoidCallback? onChangeShark;

  const GameOverScreen({
    super.key,
    required this.isVictory,
    required this.score,
    required this.highScore,
    required this.cause,
    required this.survivalTime,
    this.fishEaten = 0,
    this.predatorsAvoided = 0,
    this.speciesName,
    required this.onRetry,
    required this.onMenu,
    this.onChangeShark,
  });

  Color get _accent => isVictory ? OceanTheme.sunnyYellow : OceanTheme.coralRed;
  bool get _isNewRecord => score > highScore;

  String get _timeStr {
    final minutes = survivalTime ~/ 60;
    final seconds = (survivalTime % 60).floor();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > c.maxHeight && c.maxWidth > 560;
        final card = Container(
          padding: EdgeInsets.all(wide ? 20 : 28),
          decoration: BoxDecoration(
            color: OceanTheme.midBlue,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _accent, width: 2),
            boxShadow: [
              BoxShadow(
                color: _accent.withValues(alpha: 0.3),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: wide
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: Center(child: _header(compact: true))),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 2,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _stats(compact: true),
                            const SizedBox(height: 14),
                            _buttons(horizontal: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _header(compact: false),
                    const SizedBox(height: 24),
                    _stats(compact: false),
                    const SizedBox(height: 24),
                    _buttons(horizontal: false),
                  ],
                ),
        );

        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(wide ? 12 : 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 760 : 420),
              child: card,
            ),
          ),
        );
      },
    );
  }

  Widget _header({required bool compact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isVictory ? Icons.emoji_events : Icons.sentiment_very_dissatisfied,
          size: compact ? 56 : 72,
          color: _accent,
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            isVictory ? 'SURVIVANT !' : 'GAME OVER',
            style: TextStyle(
              fontSize: compact ? 28 : 32,
              fontWeight: FontWeight.w900,
              color: _accent,
              letterSpacing: 1.5,
            ),
          ),
        ),
        if (speciesName != null) ...[
          const SizedBox(height: 4),
          Text(
            speciesName!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: OceanTheme.foamWhite.withValues(alpha: 0.7),
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (!isVictory)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: OceanTheme.coralRed.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Cause : ${_causeText()}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: OceanTheme.coralRed,
              ),
            ),
          ),
        if (_isNewRecord) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [OceanTheme.sunnyYellow, OceanTheme.sunnyDark],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.new_releases,
                  color: OceanTheme.abyssBlack,
                  size: 18,
                ),
                SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'NOUVEAU RECORD !',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: OceanTheme.abyssBlack,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _stats({required bool compact}) {
    final best = _isNewRecord ? score : highScore;
    final rows = [
      _StatRow(
        label: 'SCORE',
        value: score.toString(),
        isHighlight: _isNewRecord,
        icon: Icons.star,
        iconColor: OceanTheme.sunnyYellow,
      ),
      _StatRow(
        label: 'MEILLEUR',
        value: best.toString(),
        icon: Icons.emoji_events,
        iconColor: OceanTheme.sunnyYellow,
      ),
      _StatRow(
        label: 'SURVIE',
        value: _timeStr,
        icon: Icons.timer,
        iconColor: OceanTheme.lagoonBlue,
      ),
      _StatRow(
        label: 'POISSONS',
        value: fishEaten.toString(),
        icon: Icons.set_meal,
        iconColor: OceanTheme.sunnyDark,
      ),
      _StatRow(
        label: 'ESQUIVES',
        value: predatorsAvoided.toString(),
        icon: Icons.shield,
        iconColor: OceanTheme.coralRed,
      ),
    ];

    return Container(
      padding: EdgeInsets.all(compact ? 14 : 20),
      decoration: BoxDecoration(
        color: OceanTheme.deepBlue.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: OceanTheme.lagoonBlue.withValues(alpha: 0.2)),
      ),
      child: compact
          ? Column(
              children: [
                Row(
                  children: [
                    Expanded(child: rows[0]),
                    Expanded(child: rows[1]),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: rows[2]),
                    Expanded(child: rows[3]),
                    Expanded(child: rows[4]),
                  ],
                ),
              ],
            )
          : Column(
              children: [
                rows[0],
                const SizedBox(height: 12),
                rows[1],
                const SizedBox(height: 12),
                rows[2],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: rows[3]),
                    Expanded(child: rows[4]),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buttons({required bool horizontal}) {
    final retry = GameButton(
      label: 'REJOUER',
      icon: Icons.replay,
      isFullWidth: true,
      height: horizontal ? 50 : 56,
      onPressed: onRetry,
    );
    final change = onChangeShark == null
        ? null
        : GameButton(
            label: 'REQUIN',
            icon: Icons.swap_horiz_rounded,
            variant: GameButtonVariant.secondary,
            isFullWidth: true,
            height: horizontal ? 50 : 56,
            onPressed: onChangeShark,
          );
    final menu = GameButton(
      label: 'MENU',
      icon: Icons.home,
      variant: GameButtonVariant.secondary,
      isFullWidth: true,
      height: horizontal ? 50 : 56,
      onPressed: onMenu,
    );

    if (horizontal) {
      return Row(
        children: [
          Expanded(flex: 3, child: retry),
          if (change != null) ...[
            const SizedBox(width: 10),
            Expanded(flex: 2, child: change),
          ],
          const SizedBox(width: 10),
          Expanded(flex: 2, child: menu),
        ],
      );
    }
    return Column(
      children: [
        retry,
        if (change != null) ...[const SizedBox(height: 12), change],
        const SizedBox(height: 12),
        menu,
      ],
    );
  }

  String _causeText() {
    switch (cause) {
      case GameResultCause.starvation:
        return 'Faim';
      case GameResultCause.predator:
        return 'Prédateur';
      case GameResultCause.trap:
        return 'Piège';
      case GameResultCause.timeLimit:
        return 'Temps écoulé';
    }
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final bool isHighlight;

  const _StatRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: OceanTheme.foamWhite.withValues(alpha: 0.7),
                  letterSpacing: 0.5,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: isHighlight ? 22 : 19,
                    fontWeight: FontWeight.w800,
                    color: isHighlight
                        ? OceanTheme.sunnyYellow
                        : OceanTheme.foamWhite,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
