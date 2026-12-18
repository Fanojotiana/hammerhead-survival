/// Configuration centrale du gameplay de Hammerhead Survival.
library;

enum FishType { sardine, mackerel, tuna, goldenFish }

enum PredatorType {
  greatWhiteShark,
  orca,
  giantJellyfish,
  fishingNet,

  /// Requin-bouledogue : plus petit, très agile, attaque en meute de 2.
  bullShark,
}

enum GameResultCause { starvation, predator, trap, timeLimit }

enum GameState { ready, playing, paused, gameOver, victory }

class FishReward {
  final double health;
  final double hunger;
  final double energy;
  final int score;

  const FishReward({
    required this.health,
    required this.hunger,
    required this.energy,
    required this.score,
  });
}

class PredatorStats {
  final double damage;
  final double speed;
  final double detectionRadius;
  final bool chasesPlayer;

  const PredatorStats({
    required this.damage,
    required this.speed,
    required this.detectionRadius,
    required this.chasesPlayer,
  });
}

class DifficultyPhase {
  final double startTime;
  final double predatorSpawnMultiplier;
  final double predatorSpeedMultiplier;
  final double fishSpawnMultiplier;
  final int maxPredators;
  final String name;

  const DifficultyPhase({
    required this.startTime,
    required this.predatorSpawnMultiplier,
    required this.predatorSpeedMultiplier,
    required this.fishSpawnMultiplier,
    required this.maxPredators,
    required this.name,
  });
}

class GameConfig {
  const GameConfig();

  // --- Stats du joueur ---
  static const double maxHealth = 100;
  static const double maxHunger = 100;
  static const double maxEnergy = 100;

  /// Faim perdue par seconde.
  static const double hungerDecayRate = 0.5;

  /// Énergie regagnée par seconde (si < max).
  static const double energyRegenRate = 0.3;

  /// Énergie consommée en permanence par seconde.
  static const double energyDecayRate = 0.2;

  /// Santé perdue par seconde quand la faim est à 0.
  static const double starvationDamageRate = 1.0;

  // --- Sprint ---
  static const double sprintEnergyCost = 5.0; // par seconde
  static const double sprintHungerCost = 0.3; // par seconde
  static const double sprintMinEnergy = 20;
  static const double sprintSpeedMultiplier = 1.8;

  // --- Morsure ---
  static const double biteHungerCost = 1;
  static const double biteEnergyCost = 2;
  static const double biteCooldown = 0.5;
  static const double biteRange = 55;

  // --- Combat ---
  static const double invincibilityDuration = 0.8;

  // --- Monde ---
  static const double worldWidth = 2400;
  static const double worldHeight = 2400;
  static const double playerSpeed = 170;
  static const double playerRadius = 26;

  /// Durée de survie pour gagner (10 minutes).
  static const double victoryTime = 600;

  // --- Score ---
  static const int scorePerPredatorAvoided = 5;
  static const int scorePerSprintSecond = 2;
  static const int scorePerSurvivalSecond = 1;
  static const int victoryMultiplier = 2;

  static const Map<FishType, FishReward> fishRewards = {
    FishType.sardine: FishReward(health: 0, hunger: 8, energy: 3, score: 10),
    FishType.mackerel: FishReward(health: 0, hunger: 15, energy: 8, score: 25),
    FishType.tuna: FishReward(health: 5, hunger: 25, energy: 15, score: 50),
    FishType.goldenFish: FishReward(
      health: 15,
      hunger: 40,
      energy: 30,
      score: 150,
    ),
  };

  /// Probabilité relative d'apparition de chaque poisson.
  static const Map<FishType, double> fishSpawnWeights = {
    FishType.sardine: 0.55,
    FishType.mackerel: 0.28,
    FishType.tuna: 0.14,
    FishType.goldenFish: 0.03,
  };

  static const Map<PredatorType, PredatorStats> predatorStats = {
    PredatorType.greatWhiteShark: PredatorStats(
      damage: 20,
      speed: 140,
      detectionRadius: 380,
      chasesPlayer: true,
    ),
    PredatorType.orca: PredatorStats(
      damage: 30,
      speed: 165,
      detectionRadius: 440,
      chasesPlayer: true,
    ),
    PredatorType.giantJellyfish: PredatorStats(
      damage: 10,
      speed: 30,
      detectionRadius: 0,
      chasesPlayer: false,
    ),
    PredatorType.fishingNet: PredatorStats(
      damage: 15,
      speed: 18,
      detectionRadius: 0,
      chasesPlayer: false,
    ),
    PredatorType.bullShark: PredatorStats(
      damage: 15,
      speed: 150,
      detectionRadius: 340,
      chasesPlayer: true,
    ),
  };

  static const List<DifficultyPhase> phases = [
    DifficultyPhase(
      startTime: 0,
      predatorSpawnMultiplier: 1.0,
      predatorSpeedMultiplier: 1.0,
      fishSpawnMultiplier: 1.0,
      maxPredators: 3,
      name: 'Eaux calmes',
    ),
    DifficultyPhase(
      startTime: 60,
      predatorSpawnMultiplier: 1.2,
      predatorSpeedMultiplier: 1.05,
      fishSpawnMultiplier: 0.95,
      maxPredators: 4,
      name: 'Courants',
    ),
    DifficultyPhase(
      startTime: 180,
      predatorSpawnMultiplier: 1.5,
      predatorSpeedMultiplier: 1.12,
      fishSpawnMultiplier: 0.9,
      maxPredators: 6,
      name: 'Eaux troubles',
    ),
    DifficultyPhase(
      startTime: 300,
      predatorSpawnMultiplier: 2.0,
      predatorSpeedMultiplier: 1.2,
      fishSpawnMultiplier: 0.85,
      maxPredators: 8,
      name: 'Abysses',
    ),
  ];

  /// Intervalle de base entre deux apparitions de prédateurs (s).
  static const double basePredatorSpawnInterval = 7;
  static const int baseFishCount = 18;
}
