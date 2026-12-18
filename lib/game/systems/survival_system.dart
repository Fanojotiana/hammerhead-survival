import '../components/player/hammerhead_stats.dart';
import '../config/game_config.dart';

/// Gère le temps de survie, la progression de difficulté et le score.
class SurvivalSystem {
  final HammerheadStats stats;
  final GameConfig config;

  double _elapsedTime = 0;
  DifficultyPhase _currentPhase = GameConfig.phases.first;

  SurvivalSystem({required this.stats, this.config = const GameConfig()});

  double get elapsedTime => _elapsedTime;
  DifficultyPhase get currentPhase => _currentPhase;
  int get currentPhaseIndex => GameConfig.phases.indexOf(_currentPhase);

  /// Temps restant avant la victoire.
  double get remainingTime => (GameConfig.victoryTime - _elapsedTime).clamp(
    0.0,
    GameConfig.victoryTime,
  );

  /// Fait avancer la simulation de survie de [dt] secondes.
  void update(double dt) {
    if (stats.isDead) return;
    _elapsedTime += dt;
    _currentPhase = _phaseFor(_elapsedTime);

    stats.applySprintCosts(dt);
    stats.applyHungerDecay(dt);
    stats.applyEnergyDecay(dt);
    stats.applyHealthDecayWhenStarving(dt);
    stats.applyRegen(dt);
    stats.update(dt);
  }

  bool checkVictory() => _elapsedTime >= GameConfig.victoryTime;

  int calculateScore({
    required int fishEatenScore,
    required int predatorAvoidedCount,
    required double sprintDurationTotal,
    required bool isVictory,
  }) {
    final base =
        fishEatenScore +
        predatorAvoidedCount * GameConfig.scorePerPredatorAvoided +
        sprintDurationTotal.floor() * GameConfig.scorePerSprintSecond +
        _elapsedTime.floor() * GameConfig.scorePerSurvivalSecond;
    return isVictory ? base * GameConfig.victoryMultiplier : base;
  }

  void reset() {
    _elapsedTime = 0;
    _currentPhase = GameConfig.phases.first;
    stats.reset();
  }

  static DifficultyPhase _phaseFor(double time) {
    var phase = GameConfig.phases.first;
    for (final p in GameConfig.phases) {
      if (time >= p.startTime) phase = p;
    }
    return phase;
  }
}
