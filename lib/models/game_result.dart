import '../game/config/game_config.dart';

class GameResult {
  final bool isVictory;
  final GameResultCause cause;
  final int score;
  final int highScore;
  final double survivalTime;
  final int fishEaten;
  final int predatorsAvoided;
  final double sprintDuration;
  final DateTime timestamp;

  GameResult({
    required this.isVictory,
    required this.cause,
    required this.score,
    required this.highScore,
    required this.survivalTime,
    required this.fishEaten,
    required this.predatorsAvoided,
    required this.sprintDuration,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  String get causeText {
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

  String get formattedTime {
    final minutes = survivalTime ~/ 60;
    final seconds = (survivalTime % 60).floor();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  bool get isNewRecord => score > highScore;

  Map<String, dynamic> toJson() => {
    'isVictory': isVictory,
    'cause': cause.index,
    'score': score,
    'highScore': highScore,
    'survivalTime': survivalTime,
    'fishEaten': fishEaten,
    'predatorsAvoided': predatorsAvoided,
    'sprintDuration': sprintDuration,
    'timestamp': timestamp.toIso8601String(),
  };

  factory GameResult.fromJson(Map<String, dynamic> json) => GameResult(
    isVictory: json['isVictory'] as bool,
    cause: GameResultCause.values[json['cause'] as int],
    score: json['score'] as int,
    highScore: json['highScore'] as int,
    survivalTime: (json['survivalTime'] as num).toDouble(),
    fishEaten: json['fishEaten'] as int,
    predatorsAvoided: json['predatorsAvoided'] as int,
    sprintDuration: (json['sprintDuration'] as num).toDouble(),
    timestamp: DateTime.parse(json['timestamp'] as String),
  );
}
