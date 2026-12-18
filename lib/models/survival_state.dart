import '../game/config/game_config.dart';

class SurvivalState {
  final double health;
  final double hunger;
  final double energy;
  final int score;
  final double elapsedTime;
  final GameState gameState;
  final int highScore;

  SurvivalState({
    required this.health,
    required this.hunger,
    required this.energy,
    required this.score,
    required this.elapsedTime,
    required this.gameState,
    required this.highScore,
  });

  Map<String, dynamic> toJson() => {
    'health': health,
    'hunger': hunger,
    'energy': energy,
    'score': score,
    'elapsedTime': elapsedTime,
    'gameState': gameState.index,
    'highScore': highScore,
  };

  factory SurvivalState.fromJson(Map<String, dynamic> json) => SurvivalState(
    health: (json['health'] as num).toDouble(),
    hunger: (json['hunger'] as num).toDouble(),
    energy: (json['energy'] as num).toDouble(),
    score: json['score'] as int,
    elapsedTime: (json['elapsedTime'] as num).toDouble(),
    gameState: GameState.values[json['gameState'] as int],
    highScore: json['highScore'] as int,
  );

  SurvivalState copyWith({
    double? health,
    double? hunger,
    double? energy,
    int? score,
    double? elapsedTime,
    GameState? gameState,
    int? highScore,
  }) => SurvivalState(
    health: health ?? this.health,
    hunger: hunger ?? this.hunger,
    energy: energy ?? this.energy,
    score: score ?? this.score,
    elapsedTime: elapsedTime ?? this.elapsedTime,
    gameState: gameState ?? this.gameState,
    highScore: highScore ?? this.highScore,
  );
}
