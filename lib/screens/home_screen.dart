import 'package:flutter/material.dart';

import '../app/navigation.dart';
import '../app/theme.dart';
import '../services/storage_service.dart';
import '../widgets/game_button.dart';
import '../widgets/ocean_background.dart';
import '../game/config/shark_species.dart';
import 'shark_select_screen.dart';
import 'game_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _titleController;
  late final Animation<double> _titleScale;
  final StorageService _storage = StorageService();
  int _highScore = 0;
  int _gamesPlayed = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _titleController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
    _titleScale = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _titleController, curve: Curves.easeInOut),
    );
  }

  Future<void> _loadStats() async {
    await _storage.initialize();
    if (!mounted) return;
    setState(() {
      _highScore = _storage.getHighScore();
      _gamesPlayed = _storage.getGamesPlayed();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
    // Les données ont pu être réinitialisées
    await _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > c.maxHeight;
              if (wide) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: _buildBranding(compact: true),
                          ),
                        ),
                      ),
                      const SizedBox(width: 32),
                      SizedBox(
                        width: 320,
                        child: Center(
                          child: SingleChildScrollView(child: _buildButtons()),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 24,
                        ),
                        child: Column(
                          children: [
                            _buildBranding(compact: false),
                            const SizedBox(height: 28),
                            _buildButtons(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBranding({required bool compact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: compact ? 100 : 150,
          width: compact ? 260 : 300,
          child: const SwimmingShark(
            species: SharkSpecies.hammerhead,
            scale: 2,
          ),
        ),
        const SizedBox(height: 6),
        ScaleTransition(
          scale: _titleScale,
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                OceanTheme.lagoonBlue,
                OceanTheme.sunnyYellow,
                OceanTheme.coralRed,
              ],
            ).createShader(bounds),
            child: Text(
              'HAMMERHEAD\nSURVIVAL',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compact ? 36 : 42,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 2,
                height: 1.05,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Mangez. Fuyez. Survivez.',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            letterSpacing: 1,
            color: OceanTheme.foamWhite.withValues(alpha: 0.75),
          ),
        ),
        SizedBox(height: compact ? 14 : 28),
        _buildRecord(),
      ],
    );
  }

  Widget _buildButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameButton(
          label: 'JOUER',
          icon: Icons.play_arrow_rounded,
          isFullWidth: true,
          height: 60,
          onPressed: () => AppNavigation.pushGameScreen(context),
        ),
        const SizedBox(height: 12),
        GameButton(
          label: 'COMMENT JOUER',
          icon: Icons.help_outline_rounded,
          variant: GameButtonVariant.secondary,
          isFullWidth: true,
          height: 52,
          onPressed: _showHowToPlay,
        ),
        const SizedBox(height: 12),
        GameButton(
          label: 'OPTIONS',
          icon: Icons.settings_rounded,
          variant: GameButtonVariant.secondary,
          isFullWidth: true,
          height: 52,
          onPressed: _openSettings,
        ),
        const SizedBox(height: 6),
        GameButton(
          label: 'CRÉDITS',
          icon: Icons.info_outline_rounded,
          variant: GameButtonVariant.ghost,
          isFullWidth: true,
          height: 44,
          onPressed: _showCredits,
        ),
      ],
    );
  }

  Widget _buildRecord() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey(_highScore),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        decoration: BoxDecoration(
          color: OceanTheme.abyssBlack.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: OceanTheme.sunnyYellow.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: OceanTheme.sunnyYellow,
              size: 26,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _highScore > 0 ? 'MEILLEUR SCORE' : 'AUCUN RECORD',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: OceanTheme.foamWhite.withValues(alpha: 0.7),
                    ),
                  ),
                  Text(
                    _highScore > 0 ? '$_highScore' : 'À vous de jouer !',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: OceanTheme.foamWhite,
                    ),
                  ),
                ],
              ),
            ),
            if (_gamesPlayed > 0) ...[
              const SizedBox(width: 18),
              Container(
                width: 1,
                height: 34,
                color: OceanTheme.foamWhite.withValues(alpha: 0.2),
              ),
              const SizedBox(width: 18),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PARTIES',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: OceanTheme.foamWhite.withValues(alpha: 0.7),
                    ),
                  ),
                  Text(
                    '$_gamesPlayed',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: OceanTheme.foamWhite,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showHowToPlay() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OceanTheme.midBlue,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Comment jouer',
          style: TextStyle(color: OceanTheme.foamWhite),
        ),
        content: const SizedBox(
          width: 620,
          child: SingleChildScrollView(child: HowToPlayList()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Compris !'),
          ),
        ],
      ),
    );
  }

  void _showCredits() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OceanTheme.midBlue,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Crédits',
          style: TextStyle(color: OceanTheme.foamWhite),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hammerhead Survival',
              style: TextStyle(
                color: OceanTheme.foamWhite,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Développé avec Flutter',
              style: TextStyle(color: OceanTheme.foamWhite),
            ),
            SizedBox(height: 8),
            Text(
              'Graphismes vectoriels dessinés en code',
              style: TextStyle(color: OceanTheme.foamWhite),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}
