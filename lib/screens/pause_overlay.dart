import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../widgets/game_button.dart';

class PauseOverlay extends StatelessWidget {
  final VoidCallback onResume;
  final VoidCallback onQuit;

  const PauseOverlay({super.key, required this.onResume, required this.onQuit});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          width: 380,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: OceanTheme.midBlue,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: OceanTheme.lagoonBlue.withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: OceanTheme.abyssBlack.withValues(alpha: 0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.pause_circle_filled,
                size: 48,
                color: OceanTheme.lagoonBlue,
              ),
              const SizedBox(height: 16),
              const Text(
                'PAUSE',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: OceanTheme.foamWhite,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 20),
              GameButton(
                label: 'REPRENDRE',
                icon: Icons.play_arrow,
                variant: GameButtonVariant.primary,
                isFullWidth: true,
                onPressed: onResume,
              ),
              const SizedBox(height: 16),
              GameButton(
                label: 'QUITTER',
                icon: Icons.home,
                variant: GameButtonVariant.secondary,
                isFullWidth: true,
                onPressed: onQuit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
