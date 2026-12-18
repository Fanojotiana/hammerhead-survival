import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../app/navigation.dart';
import '../app/theme.dart';
import '../game/config/game_config.dart';
import '../game/config/shark_species.dart';
import '../game/hammerhead_world.dart';
import '../game/rendering/game_painter.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../utils/extensions.dart';
import '../widgets/action_button.dart';
import '../widgets/game_button.dart';
import '../widgets/joystick.dart';
import '../widgets/stat_bar.dart';
import 'game_over_screen.dart';
import 'pause_overlay.dart';
import 'shark_select_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.species = SharkSpecies.hammerhead});

  final SharkSpecies species;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final StorageService _storage = StorageService();
  final AudioService _audio = AudioService();
  late final HammerheadWorld _world;
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  bool _loaded = false;
  bool _vibration = true;
  bool _joystickLeft = true;
  bool _showFps = false;
  bool _showTutorial = false;

  double _countdown = 0;
  double _goBanner = 0;
  double _fps = 60;

  GameEndData? _endData;
  int _previousHighScore = 0;

  String? _phaseBanner;
  Timer? _phaseTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _world = HammerheadWorld(
      onGameEnd: _onGameEnd,
      onHaptic: _haptic,
      onSound: _audio.play,
      species: widget.species,
    );
    _world.phaseNotifier.addListener(_onPhaseChanged);
    _ticker = createTicker(_tick)..start();
    _init();
  }

  Future<void> _init() async {
    await _storage.initialize();
    if (!mounted) return;
    setState(() {
      _vibration = _storage.getVibration();
      _joystickLeft = _storage.getJoystickLeft();
      _showFps = _storage.getShowFps();
      _showTutorial = !_storage.getTutorialSeen();
      _loaded = true;
      if (!_showTutorial) _countdown = 3;
    });
  }

  @override
  void dispose() {
    _audio.setDucked(false);
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _phaseTimer?.cancel();
    _ticker.dispose();
    _world.phaseNotifier.removeListener(_onPhaseChanged);
    _world.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _world.isPlaying) {
      _pause();
    }
  }

  // ---------------------------------------------------------------------------
  // Boucle
  // ---------------------------------------------------------------------------

  void _tick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 1 / 60
        : (elapsed - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = elapsed;
    if (dt > 0) _fps = _fps * 0.9 + (1 / dt) * 0.1;

    // Compte à rebours avant le départ
    if (_loaded &&
        _world.state == GameState.ready &&
        !_showTutorial &&
        _countdown > 0) {
      final before = _countdown.ceil();
      _countdown -= dt;
      if (_countdown <= 0) {
        _countdown = 0;
        _goBanner = 1;
        _world.start();
        _audio.play(GameSound.go);
        _haptic(HapticKind.medium);
        setState(() {});
      } else if (_countdown.ceil() != before) {
        _audio.play(GameSound.tick);
        _haptic(HapticKind.light);
        setState(() {});
      }
    }
    if (_goBanner > 0) {
      _goBanner -= dt * 1.4;
      if (_goBanner <= 0) {
        _goBanner = 0;
        setState(() {});
      }
    }

    _world.update(dt);
  }

  // ---------------------------------------------------------------------------
  // Événements
  // ---------------------------------------------------------------------------

  void _haptic(HapticKind kind) {
    if (!_vibration) return;
    switch (kind) {
      case HapticKind.light:
        HapticFeedback.selectionClick();
      case HapticKind.medium:
        HapticFeedback.lightImpact();
      case HapticKind.heavy:
        HapticFeedback.heavyImpact();
    }
  }

  void _onPhaseChanged() {
    final index = _world.phaseNotifier.value;
    if (index == 0) return;
    final phase = GameConfig.phases[index];
    _phaseTimer?.cancel();
    _audio.play(GameSound.phase);
    setState(() => _phaseBanner = 'Phase ${index + 1} · ${phase.name}');
    _phaseTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _phaseBanner = null);
    });
  }

  Future<void> _onGameEnd(GameEndData data) async {
    unawaited(_audio.setDucked(true));
    final previous = _storage.getHighScore();
    await _storage.setHighScore(data.score);
    await _storage.setLastScore(data.score);
    await _storage.addPlayTime(data.survivalTime.floor());
    await _storage.addFishEaten(data.fishEaten);
    await _storage.incrementGamesPlayed();

    // Laisse le temps de voir l'animation de fin
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _previousHighScore = previous;
      _endData = data;
    });
  }

  void _pause() {
    _world.pause();
    _audio.setDucked(true);
    setState(() {});
  }

  void _resume() {
    _lastTick = Duration.zero;
    _world.resume();
    _audio.setDucked(false);
    setState(() {});
  }

  void _retry() {
    _world.reset();
    _audio.setDucked(false);
    _lastTick = Duration.zero;
    setState(() {
      _endData = null;
      _phaseBanner = null;
      _countdown = 3;
    });
  }

  void _quit() => AppNavigation.pushHomeScreen(context);

  void _changeShark() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(builder: (_) => const SharkSelectScreen()),
  );

  Future<void> _closeTutorial() async {
    setState(() {
      _showTutorial = false;
      _countdown = 3;
    });
    await _storage.setTutorialSeen(true);
  }

  void _handleBack() {
    if (_endData != null) {
      _quit();
    } else if (_world.state == GameState.paused) {
      _resume();
    } else if (_world.isPlaying) {
      _pause();
    } else if (_world.state == GameState.ready) {
      Navigator.of(context).pop();
    }
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: OceanTheme.abyssBlack,
        body: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                _world.setViewport(constraints.biggest);
                return RepaintBoundary(
                  child: CustomPaint(
                    painter: GamePainter(_world),
                    size: constraints.biggest,
                  ),
                );
              },
            ),
            if (_loaded) _buildHud(),
            if (_loaded) _buildControls(),
            if (_phaseBanner != null) _buildPhaseBanner(),
            if (_countdown > 0 && !_showTutorial) _buildCountdown(),
            if (_goBanner > 0) _buildGoBanner(),
            if (_showFps) _buildFps(),
            if (_world.state == GameState.paused) _buildPause(),
            if (_showTutorial) _buildTutorial(),
            if (_endData != null) _buildGameOver(),
          ],
        ),
      ),
    );
  }

  Widget _panel({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(10),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: OceanTheme.abyssBlack.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: OceanTheme.lagoonBlue.withValues(alpha: 0.25),
        ),
      ),
      child: child,
    );
  }

  Widget _buildHud() {
    final stats = _world.stats;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _panel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<double>(
                    valueListenable: stats.healthNotifier,
                    builder: (_, v, _) =>
                        HealthBar(value: v / GameConfig.maxHealth),
                  ),
                  const SizedBox(height: 6),
                  ValueListenableBuilder<double>(
                    valueListenable: stats.hungerNotifier,
                    builder: (_, v, _) =>
                        HungerBar(value: v / GameConfig.maxHunger),
                  ),
                  const SizedBox(height: 6),
                  ValueListenableBuilder<double>(
                    valueListenable: stats.energyNotifier,
                    builder: (_, v, _) =>
                        EnergyBar(value: v / GameConfig.maxEnergy),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _panel(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: OceanTheme.sunnyYellow,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          ValueListenableBuilder<int>(
                            valueListenable: _world.scoreNotifier,
                            builder: (_, score, _) => Text(
                              '$score',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: OceanTheme.foamWhite,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RoundIconButton(
                      icon: Icons.pause_rounded,
                      tooltip: 'Pause',
                      onPressed: _world.isPlaying ? _pause : null,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<int>(
                  valueListenable: _world.secondsNotifier,
                  builder: (_, seconds, _) => _buildTimer(seconds),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimer(int seconds) {
    final progress = (seconds / GameConfig.victoryTime).clamp(0.0, 1.0);
    final phase = GameConfig.phases[_world.phaseNotifier.value];
    return _panel(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SizedBox(
        width: 120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: OceanTheme.lagoonBlue,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${seconds.toDouble().toMmSs()} / ${GameConfig.victoryTime.toMmSs()}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: OceanTheme.foamWhite,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: OceanTheme.abyssBlack.withValues(alpha: 0.5),
                valueColor: const AlwaysStoppedAnimation(
                  OceanTheme.sunnyYellow,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              phase.name,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: OceanTheme.foamWhite.withValues(alpha: 0.7),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    final joystick = ValueListenableBuilder<bool>(
      valueListenable: _world.stats.isSprintingNotifier,
      builder: (_, sprinting, _) => Joystick(
        onDirectionChanged: _world.setInput,
        sprintActive: sprinting,
      ),
    );
    final buttons = AnimatedBuilder(
      animation: _world,
      builder: (context, _) {
        final stats = _world.stats;
        final active = _world.isPlaying;
        return SizedBox(
          width: 170,
          height: 150,
          child: Stack(
            children: [
              Positioned(
                left: _joystickLeft ? 0 : null,
                right: _joystickLeft ? null : 0,
                top: 0,
                child: SprintButton(
                  enabled: active && (stats.canSprint || stats.isSprinting),
                  isActive: stats.isSprinting,
                  energy: stats.energy / GameConfig.maxEnergy,
                  onPressed: () => _world.setSprint(true),
                  onReleased: () => _world.setSprint(false),
                ),
              ),
              Positioned(
                right: _joystickLeft ? 0 : null,
                left: _joystickLeft ? null : 0,
                bottom: 0,
                child: BiteButton(
                  enabled: active,
                  cooldown: stats.biteCooldownProgress,
                  onPressed: _world.bite,
                ),
              ),
            ],
          ),
        );
      },
    );

    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _joystickLeft
                ? [joystick, const Spacer(), buttons]
                : [buttons, const Spacer(), joystick],
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseBanner() {
    return Align(
      alignment: const Alignment(0, -0.45),
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(_phaseBanner),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.scale(scale: 0.8 + 0.2 * v, child: child),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: OceanTheme.coralDark.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: OceanTheme.coralRed.withValues(alpha: 0.4),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: OceanTheme.foamWhite,
                ),
                const SizedBox(width: 8),
                Text(
                  _phaseBanner!,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: OceanTheme.foamWhite,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCountdown() {
    final n = _countdown.ceil();
    final frac = _countdown - _countdown.floor();
    return IgnorePointer(
      child: Center(
        child: Transform.scale(
          scale: 0.8 + frac * 0.6,
          child: Text(
            '$n',
            style: TextStyle(
              fontSize: 110,
              fontWeight: FontWeight.w900,
              color: OceanTheme.foamWhite.withValues(alpha: 0.3 + 0.7 * frac),
              shadows: const [
                Shadow(color: OceanTheme.lagoonDark, blurRadius: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGoBanner() {
    return IgnorePointer(
      child: Center(
        child: Opacity(
          opacity: _goBanner.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 1 + (1 - _goBanner) * 0.4,
            child: const Text(
              'NAGEZ !',
              style: TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w900,
                color: OceanTheme.sunnyYellow,
                letterSpacing: 3,
                shadows: [Shadow(color: OceanTheme.sunnyDark, blurRadius: 24)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFps() {
    return Positioned(
      left: 12,
      bottom: 4,
      child: SafeArea(
        child: AnimatedBuilder(
          animation: _world,
          builder: (_, _) => Text(
            '${_fps.round()} FPS',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.greenAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPause() {
    return ColoredBox(
      color: OceanTheme.abyssBlack.withValues(alpha: 0.6),
      child: SafeArea(
        child: PauseOverlay(onResume: _resume, onQuit: _quit),
      ),
    );
  }

  Widget _buildGameOver() {
    final d = _endData!;
    return ColoredBox(
      color: OceanTheme.abyssBlack.withValues(alpha: 0.65),
      child: SafeArea(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.scale(scale: 0.85 + 0.15 * v, child: child),
          ),
          child: GameOverScreen(
            isVictory: d.isVictory,
            score: d.score,
            highScore: _previousHighScore,
            cause: d.cause,
            survivalTime: d.survivalTime,
            fishEaten: d.fishEaten,
            predatorsAvoided: d.predatorsAvoided,
            speciesName: widget.species.label,
            onRetry: _retry,
            onMenu: _quit,
            onChangeShark: _changeShark,
          ),
        ),
      ),
    );
  }

  Widget _buildTutorial() {
    return ColoredBox(
      color: OceanTheme.abyssBlack.withValues(alpha: 0.7),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: OceanTheme.midBlue,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: OceanTheme.lagoonBlue.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'COMMENT JOUER',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: OceanTheme.foamWhite,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const HowToPlayList(),
                    const SizedBox(height: 24),
                    GameButton(
                      label: "C'EST PARTI !",
                      icon: Icons.play_arrow_rounded,
                      isFullWidth: true,
                      onPressed: _closeTutorial,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Liste des règles, réutilisée par l'écran d'accueil.
class HowToPlayList extends StatelessWidget {
  const HowToPlayList({super.key});

  static const _items = [
    (
      Icons.gamepad_rounded,
      OceanTheme.lagoonBlue,
      'Joystick',
      'Déplacez votre requin-marteau.',
    ),
    (
      Icons.restaurant,
      OceanTheme.coralRed,
      'Mordre',
      'Près d\'un poisson pour le manger et regagner faim & énergie.',
    ),
    (
      Icons.flash_on,
      OceanTheme.sunnyYellow,
      'Sprint',
      'Maintenez pour accélérer et fuir. Consomme de l\'énergie.',
    ),
    (
      Icons.set_meal,
      OceanTheme.sunnyDark,
      'Faim',
      'Si elle tombe à 0, vous perdez de la vie.',
    ),
    (
      Icons.warning_amber_rounded,
      OceanTheme.coralRed,
      'Dangers',
      'Requins blancs, requins-bouledogues (en duo), orques, méduses et filets.',
    ),
    (
      Icons.emoji_events,
      OceanTheme.sunnyYellow,
      'Objectif',
      'Survivez 10 minutes pour doubler votre score !',
    ),
    (
      Icons.waves,
      OceanTheme.lagoonBlue,
      'Espèces',
      '4 requins jouables, chacun avec sa capacité : marteau, scie, mako, tigre.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth > 520 ? 2 : 1;
        final itemWidth = (c.maxWidth - (columns - 1) * 16) / columns;
        return Wrap(
          spacing: 16,
          children: [
            for (final item in _items)
              SizedBox(width: itemWidth, child: _item(item)),
          ],
        );
      },
    );
  }

  Widget _item((IconData, Color, String, String) item) {
    final (icon, color, title, text) = item;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$title  ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(
                    text: text,
                    style: TextStyle(
                      color: OceanTheme.foamWhite.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              style: const TextStyle(
                fontSize: 14,
                color: OceanTheme.foamWhite,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: OceanTheme.abyssBlack.withValues(alpha: 0.45),
      shape: CircleBorder(
        side: BorderSide(color: OceanTheme.lagoonBlue.withValues(alpha: 0.35)),
      ),
      child: IconButton(
        icon: Icon(icon),
        color: OceanTheme.foamWhite,
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}
