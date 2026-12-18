import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../models/creature_type.dart';
import '../services/audio_service.dart';
import 'components/player/hammerhead_stats.dart';
import 'config/game_config.dart';
import 'config/shark_species.dart';
import 'systems/survival_system.dart';

enum HapticKind { light, medium, heavy }

/// Données de fin de partie transmises à l'écran.
class GameEndData {
  final bool isVictory;
  final GameResultCause cause;
  final int score;
  final double survivalTime;
  final int fishEaten;
  final int predatorsAvoided;
  final double sprintDuration;

  const GameEndData({
    required this.isVictory,
    required this.cause,
    required this.score,
    required this.survivalTime,
    required this.fishEaten,
    required this.predatorsAvoided,
    required this.sprintDuration,
  });
}

// =============================================================================
// Entités
// =============================================================================

class Fish {
  Fish({required this.type, required this.position, required this.heading})
    : seed = _rng.nextDouble() * 100,
      length = type.size.x;

  final FishType type;
  final double seed;
  final double length;
  Offset position;
  double heading;
  double speed = 0;
  double turnTimer = 0;
  bool isFleeing = false;

  double get radius => length * 0.38;

  double get baseSpeed => switch (type) {
    FishType.sardine => 85,
    FishType.mackerel => 72,
    FishType.tuna => 58,
    FishType.goldenFish => 105,
  };

  double get fleeSpeed => switch (type) {
    FishType.sardine => 150,
    FishType.mackerel => 140,
    FishType.tuna => 115,
    FishType.goldenFish => 190,
  };
}

class Predator {
  Predator({required this.type, required this.position, required this.heading})
    : seed = _rng.nextDouble() * 100,
      length = type.size.x;

  final PredatorType type;
  final double seed;
  final double length;
  Offset position;
  double heading;
  double speed = 0;
  double age = 0;
  double retreatTimer = 0;
  double chaseTimer = 0;
  double wanderTimer = 0;
  bool hitThisEncounter = false;
  bool wasNear = false;

  bool get isChaser => GameConfig.predatorStats[type]!.chasesPlayer;
  bool get isChasing => chaseTimer > 0 && retreatTimer <= 0;
  PredatorStats get stats => GameConfig.predatorStats[type]!;

  /// Cercles de collision (centre local le long de l'axe, rayon).
  List<(double, double)> get hitCircles => switch (type) {
    PredatorType.greatWhiteShark => [
      (length * 0.22, length * 0.13),
      (-length * 0.05, length * 0.14),
      (-length * 0.28, length * 0.09),
    ],
    PredatorType.orca => [
      (length * 0.2, length * 0.15),
      (-length * 0.08, length * 0.16),
      (-length * 0.3, length * 0.1),
    ],
    PredatorType.giantJellyfish => [(0, length * 0.36)],
    PredatorType.fishingNet => [(0, length * 0.42)],
    PredatorType.bullShark => [
      (length * 0.2, length * 0.14),
      (-length * 0.06, length * 0.15),
      (-length * 0.28, length * 0.09),
    ],
  };
}

enum ParticleKind { bubble, spark, blood, ring }

class Particle {
  Particle({
    required this.position,
    required this.velocity,
    required this.life,
    required this.size,
    required this.color,
    this.kind = ParticleKind.bubble,
  }) : maxLife = life;

  Offset position;
  Offset velocity;
  double life;
  final double maxLife;
  final double size;
  final Color color;
  final ParticleKind kind;

  double get progress => 1 - (life / maxLife).clamp(0.0, 1.0);
}

class FloatingText {
  FloatingText({
    required this.position,
    required this.text,
    required this.color,
    this.life = 1.1,
    this.fontSize = 18,
  }) : maxLife = life;

  Offset position;
  final String text;
  final Color color;
  final double fontSize;
  double life;
  final double maxLife;

  double get progress => 1 - (life / maxLife).clamp(0.0, 1.0);
}

class Seaweed {
  const Seaweed(this.x, this.height, this.phase, this.color);
  final double x;
  final double height;
  final double phase;
  final Color color;
}

class Rock {
  const Rock(this.center, this.rx, this.ry, this.color);
  final Offset center;
  final double rx;
  final double ry;
  final Color color;
}

final math.Random _rng = math.Random();

// =============================================================================
// Monde
// =============================================================================

/// Simulation complète d'une partie. Notifie ses auditeurs à chaque frame
/// (utilisé comme `repaint` du peintre).
class HammerheadWorld extends ChangeNotifier {
  HammerheadWorld({
    this.onGameEnd,
    this.onHaptic,
    this.onSound,
    this.species = SharkSpecies.hammerhead,
  }) {
    stats = HammerheadStats(onDeath: _handleDeath)
      ..damageMultiplier = species.damageTaken
      ..hungerMultiplier = species.hungerRate
      ..sprintCostMultiplier = species.sprintCost
      ..regenWhenFed = species.regenWhenFed;
    survival = SurvivalSystem(stats: stats);
    _generateDecor();
    reset();
  }

  final void Function(GameEndData data)? onGameEnd;
  final void Function(HapticKind kind)? onHaptic;
  final void Function(GameSound sound)? onSound;

  /// Espèce de requin jouée.
  final SharkSpecies species;
  double _dangerSoundCooldown = 0;

  late final HammerheadStats stats;
  late final SurvivalSystem survival;

  // --- HUD ---
  final ValueNotifier<int> scoreNotifier = ValueNotifier(0);
  final ValueNotifier<int> secondsNotifier = ValueNotifier(0);
  final ValueNotifier<int> phaseNotifier = ValueNotifier(0);
  final ValueNotifier<bool> canBiteNotifier = ValueNotifier(true);

  // --- État ---
  GameState state = GameState.ready;
  Size viewport = const Size(400, 800);
  double time = 0;

  // --- Joueur ---
  Offset playerPosition = Offset.zero;
  Offset playerVelocity = Offset.zero;
  double playerHeading = 0;
  double biteAnimation = 0;
  double trapSlowTimer = 0;
  Offset _input = Offset.zero;
  bool _sprintHeld = false;
  double _bubbleTimer = 0;

  // --- Caméra & effets ---
  Offset camera = Offset.zero;
  double shake = 0;
  double hitFlash = 0;
  double eatFlash = 0;

  // --- Entités ---
  final List<Fish> fishes = [];
  final List<Predator> predators = [];
  final List<Particle> particles = [];
  final List<FloatingText> texts = [];
  final List<Seaweed> seaweeds = [];
  final List<Rock> rocks = [];
  late final List<double> seabedProfile;

  // --- Statistiques de partie ---
  int fishScore = 0;
  int fishEaten = 0;
  int predatorsAvoided = 0;
  double sprintDuration = 0;
  double _predatorSpawnTimer = 0;

  static const double seabedHeight = 110;
  static const double surfaceMargin = 50;

  double get worldWidth => GameConfig.worldWidth;
  double get worldHeight => GameConfig.worldHeight;
  Offset get playerForward =>
      Offset(math.cos(playerHeading), math.sin(playerHeading));
  Offset get mouthPosition =>
      playerPosition + playerForward * species.mouthOffset;

  /// Portée effective de la morsure.
  double get biteRange => GameConfig.biteRange * species.biteReach;
  bool get isPlaying => state == GameState.playing;
  bool get isOver => state == GameState.gameOver || state == GameState.victory;

  // ---------------------------------------------------------------------------
  // Cycle de vie
  // ---------------------------------------------------------------------------

  void reset() {
    survival.reset();
    state = GameState.ready;
    time = 0;
    playerPosition = Offset(worldWidth / 2, worldHeight * 0.4);
    playerVelocity = Offset.zero;
    playerHeading = 0;
    biteAnimation = 0;
    trapSlowTimer = 0;
    _input = Offset.zero;
    _sprintHeld = false;
    shake = 0;
    hitFlash = 0;
    eatFlash = 0;
    fishes.clear();
    predators.clear();
    particles.clear();
    texts.clear();
    fishScore = 0;
    fishEaten = 0;
    predatorsAvoided = 0;
    sprintDuration = 0;
    _predatorSpawnTimer = 4;
    scoreNotifier.value = 0;
    secondsNotifier.value = 0;
    phaseNotifier.value = 0;
    canBiteNotifier.value = true;
    _snapCamera();
    for (var i = 0; i < GameConfig.baseFishCount; i++) {
      _spawnFish(initial: true);
    }
    notifyListeners();
  }

  void start() {
    if (state == GameState.ready) state = GameState.playing;
  }

  void pause() {
    if (state != GameState.playing) return;
    state = GameState.paused;
    _input = Offset.zero;
    _sprintHeld = false;
    stats.stopSprint();
    notifyListeners();
  }

  void resume() {
    if (state == GameState.paused) state = GameState.playing;
  }

  void setViewport(Size size) {
    if (size == viewport || size.isEmpty) return;
    viewport = size;
    _snapCamera();
  }

  @override
  void dispose() {
    stats.onRemove();
    scoreNotifier.dispose();
    secondsNotifier.dispose();
    phaseNotifier.dispose();
    canBiteNotifier.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Entrées
  // ---------------------------------------------------------------------------

  /// Direction du joystick : longueur 0..1.
  void setInput(Offset direction) {
    final d = direction.distance;
    _input = d > 1 ? direction / d : direction;
  }

  void setSprint(bool held) {
    _sprintHeld = held;
    if (!held) stats.stopSprint();
  }

  void bite() {
    if (!isPlaying) return;
    if (!stats.bite()) return;
    biteAnimation = 1;
    onSound?.call(GameSound.bite);
    onHaptic?.call(HapticKind.light);

    final mouth = mouthPosition;
    final inRange =
        fishes
            .where((f) => (f.position - mouth).distance < biteRange + f.radius)
            .toList()
          ..sort(
            (a, b) => (a.position - mouth).distance.compareTo(
              (b.position - mouth).distance,
            ),
          );
    if (inRange.isNotEmpty) {
      for (final f in inRange.take(species.maxBiteTargets)) {
        _eat(f);
      }
      if (inRange.length > 1 && species.maxBiteTargets > 1) {
        texts.add(
          FloatingText(
            position: playerPosition + const Offset(0, -70),
            text:
                'Combo x${math.min(inRange.length, species.maxBiteTargets)} !',
            color: const Color(0xFFFFB74D),
            fontSize: 20,
          ),
        );
      }
    } else {
      _burst(mouthPosition, 5, const Color(0xCCFFFFFF), speed: 60);
    }
  }

  // ---------------------------------------------------------------------------
  // Boucle principale
  // ---------------------------------------------------------------------------

  void update(double rawDt) {
    if (state == GameState.paused) return;
    final dt = rawDt.clamp(0.0, 1 / 30);
    time += dt;

    if (state == GameState.playing) {
      _updateSurvival(dt);
      if (state == GameState.playing) {
        _updatePlayer(dt);
        _updatePredators(dt);
        _checkCollisions();
      }
    }

    _updateFishes(dt);
    if (isOver) _updatePredators(dt);
    _updateEffects(dt);
    _updateCamera(dt);
    notifyListeners();
  }

  void _updateSurvival(double dt) {
    final wasPhase = survival.currentPhaseIndex;

    if (_sprintHeld) {
      if (!stats.isSprinting && _input.distance > 0.1) {
        stats.startSprint();
        if (stats.isSprinting) onSound?.call(GameSound.sprint);
      }
    } else {
      stats.stopSprint();
    }
    if (stats.isSprinting && _input.distance > 0.1) sprintDuration += dt;

    survival.update(dt);
    if (state != GameState.playing) return; // mort pendant la mise à jour

    if (survival.checkVictory()) {
      _endGame(victory: true);
      return;
    }

    secondsNotifier.value = survival.elapsedTime.floor();
    canBiteNotifier.value = stats.canBite;
    scoreNotifier.value = _currentScore(false);
    if (survival.currentPhaseIndex != wasPhase) {
      phaseNotifier.value = survival.currentPhaseIndex;
      onHaptic?.call(HapticKind.medium);
    }
  }

  int _currentScore(bool victory) => survival.calculateScore(
    fishEatenScore: fishScore,
    predatorAvoidedCount: predatorsAvoided,
    sprintDurationTotal: sprintDuration,
    isVictory: victory,
  );

  void _updatePlayer(double dt) {
    var maxSpeed = GameConfig.playerSpeed * species.speed;
    if (stats.isSprinting) maxSpeed *= GameConfig.sprintSpeedMultiplier;
    if (trapSlowTimer > 0) {
      trapSlowTimer -= dt;
      maxSpeed *= 0.45;
    }

    final target = _input * maxSpeed;
    final blend = 1 - math.exp(-6 * dt);
    playerVelocity = Offset.lerp(playerVelocity, target, blend)!;
    playerPosition += playerVelocity * dt;

    // Limites du monde
    playerPosition = Offset(
      playerPosition.dx.clamp(40.0, worldWidth - 40),
      playerPosition.dy.clamp(surfaceMargin, worldHeight - seabedHeight - 20),
    );

    if (playerVelocity.distance > 12) {
      playerHeading = _rotateTowards(
        playerHeading,
        playerVelocity.direction,
        8 * dt,
      );
    }

    if (biteAnimation > 0) biteAnimation = math.max(0, biteAnimation - dt * 4);

    // Bulles
    _bubbleTimer -= dt;
    if (_bubbleTimer <= 0) {
      _bubbleTimer = stats.isSprinting ? 0.04 : 0.35;
      final tail = playerPosition - playerForward * 45;
      particles.add(
        Particle(
          position: tail + _randomOffset(6),
          velocity:
              Offset(_rand(-10, 10), _rand(-40, -20)) -
              playerForward * (stats.isSprinting ? 60 : 10),
          life: _rand(0.6, 1.2),
          size: _rand(1.5, stats.isSprinting ? 4 : 3),
          color: const Color(0x99E1F5FE),
        ),
      );
    }
  }

  void _updateFishes(double dt) {
    final phase = survival.currentPhase;
    final target = (GameConfig.baseFishCount * phase.fishSpawnMultiplier)
        .round();

    for (final f in fishes) {
      final toPlayer = f.position - playerPosition;
      final dist = toPlayer.distance;
      final fleeRadius = f.type == FishType.goldenFish ? 230.0 : 170.0;
      f.isFleeing = isPlaying && dist < fleeRadius;

      double desiredSpeed;
      if (f.isFleeing) {
        f.heading = _rotateTowards(f.heading, toPlayer.direction, 5 * dt);
        desiredSpeed = f.fleeSpeed;
      } else {
        f.turnTimer -= dt;
        if (f.turnTimer <= 0) {
          f.turnTimer = _rand(1.5, 4);
          f.heading += _rand(-1.2, 1.2);
        }
        desiredSpeed =
            f.baseSpeed * (0.6 + 0.4 * math.sin(time * 1.3 + f.seed));
      }
      f.speed += (desiredSpeed - f.speed) * (1 - math.exp(-3 * dt));
      f.position +=
          Offset(math.cos(f.heading), math.sin(f.heading)) * f.speed * dt;
      _bounceInWorld(f.position, (h) => f.heading = h, f.heading, f.length);
      f.position = _clampToWater(f.position, f.length * 0.5);
    }

    // Recyclage des poissons trop loin
    fishes.removeWhere(
      (f) =>
          (f.position - playerPosition).distance > 1500 &&
          !_isVisible(f.position, 100),
    );
    while (fishes.length < target) {
      _spawnFish();
    }
  }

  void _updatePredators(double dt) {
    final phase = survival.currentPhase;

    if (isPlaying) {
      _predatorSpawnTimer -= dt;
      if (_predatorSpawnTimer <= 0) {
        _predatorSpawnTimer =
            GameConfig.basePredatorSpawnInterval /
            phase.predatorSpawnMultiplier;
        if (predators.length < phase.maxPredators) _spawnPredator();
      }
    }

    if (_dangerSoundCooldown > 0) _dangerSoundCooldown -= dt;
    for (final p in predators) {
      p.age += dt;
      final toPlayer = playerPosition - p.position;
      final dist = toPlayer.distance;
      final s = p.stats;
      double desiredHeading = p.heading;
      double desiredSpeed;

      if (p.isChaser) {
        final turnRate = switch (p.type) {
          PredatorType.orca => 2.4,
          PredatorType.bullShark => 3.0,
          _ => 2.1,
        };
        if (p.retreatTimer > 0) {
          p.retreatTimer -= dt;
          desiredHeading = (-toPlayer).direction;
          desiredSpeed = s.speed * 0.8;
        } else if (isPlaying && dist < s.detectionRadius) {
          if (p.chaseTimer == 0) {
            p.hitThisEncounter = false;
            if (isPlaying && _dangerSoundCooldown <= 0) {
              _dangerSoundCooldown = 4;
              onSound?.call(GameSound.danger);
            }
          }
          p.chaseTimer += dt;
          desiredHeading = toPlayer.direction;
          desiredSpeed = s.speed * phase.predatorSpeedMultiplier;
          // Abandon de la poursuite : le joueur a esquivé
          if (p.chaseTimer > 6) {
            p.chaseTimer = 0;
            p.retreatTimer = 3;
            if (!p.hitThisEncounter) _registerAvoid(p);
          }
        } else {
          if (p.chaseTimer > 0 && !p.hitThisEncounter && p.chaseTimer > 1.2) {
            _registerAvoid(p);
          }
          p.chaseTimer = 0;
          p.wanderTimer -= dt;
          if (p.wanderTimer <= 0) {
            p.wanderTimer = _rand(2, 4);
            // Patrouille en se rapprochant vaguement du joueur
            final bias = isPlaying ? toPlayer.direction : p.heading;
            p.heading = _lerpAngle(p.heading, bias, 0.4) + _rand(-0.8, 0.8);
          }
          desiredHeading = p.heading;
          desiredSpeed = s.speed * 0.5;
        }
        p.heading = _rotateTowards(p.heading, desiredHeading, turnRate * dt);
      } else {
        // Méduses et filets dérivent lentement
        desiredSpeed = s.speed * (0.7 + 0.3 * math.sin(time * 0.8 + p.seed));
        p.wanderTimer -= dt;
        if (p.wanderTimer <= 0) {
          p.wanderTimer = _rand(3, 6);
          p.heading += _rand(-0.7, 0.7);
        }
        final nearDist = p.length * 0.9;
        if (dist < nearDist) p.wasNear = true;
        if (p.wasNear && dist > nearDist * 2) {
          if (!p.hitThisEncounter) _registerAvoid(p);
          p.wasNear = false;
          p.hitThisEncounter = false;
        }
      }

      p.speed += (desiredSpeed - p.speed) * (1 - math.exp(-2.5 * dt));
      p.position +=
          Offset(math.cos(p.heading), math.sin(p.heading)) * p.speed * dt;
      if (!p.isChaser) {
        _bounceInWorld(p.position, (h) => p.heading = h, p.heading, p.length);
      }
      p.position = _clampToWater(p.position, p.length * 0.35);
    }

    predators.removeWhere(
      (p) =>
          (p.position - playerPosition).distance > 1800 ||
          (p.age > 50 && !_isVisible(p.position, p.length)),
    );
  }

  void _checkCollisions() {
    final playerCenter = playerPosition + playerForward * 6;
    const playerRadius = GameConfig.playerRadius;

    for (final p in predators) {
      if (p.retreatTimer > 0 && p.isChaser) continue;
      final fwd = Offset(math.cos(p.heading), math.sin(p.heading));
      for (final (along, r) in p.hitCircles) {
        final c = p.position + fwd * along;
        if ((c - playerCenter).distance < r + playerRadius) {
          _onPredatorHit(p, c);
          break;
        }
      }
      if (!isPlaying) return;
    }
  }

  void _onPredatorHit(Predator p, Offset contact) {
    if (stats.isDead || stats.isInvincible) return;
    // Son d'impact avant un éventuel game over déclenché par takeDamage.
    onSound?.call(GameSound.hurt);
    if (!stats.takeDamage(p.stats.damage, p.type)) return;
    p.hitThisEncounter = true;
    if (p.isChaser) {
      p.retreatTimer = 2.5;
      p.chaseTimer = 0;
    }

    final away = playerPosition - contact;
    final dir = away.distance == 0 ? -playerForward : away / away.distance;
    playerVelocity = dir * 380;
    if (p.type == PredatorType.fishingNet) trapSlowTimer = 1.6;

    shake = 14;
    hitFlash = 1;
    onHaptic?.call(HapticKind.heavy);
    _burst(
      contact,
      14,
      const Color(0xCCE53935),
      speed: 160,
      kind: ParticleKind.blood,
    );
    texts.add(
      FloatingText(
        position: playerPosition + const Offset(0, -50),
        text: '-${p.stats.damage.round()}',
        color: const Color(0xFFFF5252),
        fontSize: 22,
      ),
    );
  }

  void _registerAvoid(Predator p) {
    predatorsAvoided++;
    if (_isVisible(p.position, 0) ||
        (p.position - playerPosition).distance < 600) {
      texts.add(
        FloatingText(
          position: playerPosition + const Offset(0, -60),
          text: 'Esquivé +${GameConfig.scorePerPredatorAvoided}',
          color: const Color(0xFF80DEEA),
          fontSize: 15,
        ),
      );
    }
  }

  void _eat(Fish f) {
    fishes.remove(f);
    final reward = GameConfig.fishRewards[f.type]!;
    stats.eatFish(f.type);
    fishScore += reward.score;
    fishEaten++;
    eatFlash = 1;

    final golden = f.type == FishType.goldenFish;
    onSound?.call(golden ? GameSound.golden : GameSound.eat);
    _burst(
      f.position,
      golden ? 24 : 10,
      golden ? const Color(0xFFFFE082) : const Color(0xCCE1F5FE),
      speed: golden ? 200 : 110,
      kind: golden ? ParticleKind.spark : ParticleKind.bubble,
    );
    particles.add(
      Particle(
        position: f.position,
        velocity: Offset.zero,
        life: 0.4,
        size: f.length * 0.9,
        color: golden ? const Color(0xFFFFD54F) : const Color(0xFFFFFFFF),
        kind: ParticleKind.ring,
      ),
    );
    texts.add(
      FloatingText(
        position: f.position + const Offset(0, -20),
        text: '+${reward.score}',
        color: golden ? const Color(0xFFFFD54F) : const Color(0xFFFFFFFF),
        fontSize: golden ? 26 : 18,
      ),
    );
    onHaptic?.call(golden ? HapticKind.heavy : HapticKind.medium);
  }

  void _handleDeath() {
    if (state != GameState.playing) return;
    _endGame(victory: false);
  }

  void _endGame({required bool victory}) {
    state = victory ? GameState.victory : GameState.gameOver;
    stats.stopSprint();
    _input = Offset.zero;
    final score = _currentScore(victory);
    scoreNotifier.value = score;
    if (!victory) {
      _burst(
        playerPosition,
        30,
        const Color(0xCCE53935),
        speed: 200,
        kind: ParticleKind.blood,
      );
      shake = 18;
    } else {
      _burst(
        playerPosition,
        40,
        const Color(0xFFFFD54F),
        speed: 240,
        kind: ParticleKind.spark,
      );
    }
    onHaptic?.call(HapticKind.heavy);
    onSound?.call(victory ? GameSound.victory : GameSound.gameOver);
    onGameEnd?.call(
      GameEndData(
        isVictory: victory,
        cause: victory
            ? GameResultCause.timeLimit
            : (stats.deathCause ?? GameResultCause.predator),
        score: score,
        survivalTime: survival.elapsedTime,
        fishEaten: fishEaten,
        predatorsAvoided: predatorsAvoided,
        sprintDuration: sprintDuration,
      ),
    );
  }

  void _updateEffects(double dt) {
    for (final p in particles) {
      p.life -= dt;
      p.position += p.velocity * dt;
      if (p.kind == ParticleKind.bubble) {
        p.velocity = Offset(
          p.velocity.dx * (1 - 2 * dt) + math.sin(time * 6 + p.size) * 8 * dt,
          p.velocity.dy - 30 * dt,
        );
      } else {
        p.velocity = p.velocity * (1 - 3 * dt);
      }
    }
    particles.removeWhere((p) => p.life <= 0);
    if (particles.length > 350) {
      particles.removeRange(0, particles.length - 350);
    }

    for (final t in texts) {
      t.life -= dt;
      t.position += Offset(0, -40 * dt);
    }
    texts.removeWhere((t) => t.life <= 0);

    shake = math.max(0, shake - dt * 40);
    hitFlash = math.max(0, hitFlash - dt * 2.5);
    eatFlash = math.max(0, eatFlash - dt * 3);
  }

  void _updateCamera(double dt) {
    final target = _cameraTarget();
    final blend = 1 - math.exp(-5 * dt);
    camera = Offset.lerp(camera, target, blend)!;
  }

  void _snapCamera() => camera = _cameraTarget();

  Offset _cameraTarget() {
    final lead = playerVelocity * 0.25;
    var x = playerPosition.dx + lead.dx - viewport.width / 2;
    var y = playerPosition.dy + lead.dy - viewport.height / 2;
    final maxX = worldWidth - viewport.width;
    final maxY = worldHeight - viewport.height;
    x = maxX > 0 ? x.clamp(0.0, maxX) : maxX / 2;
    y = maxY > 0 ? y.clamp(-40.0, maxY) : maxY / 2;
    return Offset(x, y);
  }

  // ---------------------------------------------------------------------------
  // Apparitions
  // ---------------------------------------------------------------------------

  void _spawnFish({bool initial = false}) {
    final type = _weightedPick(GameConfig.fishSpawnWeights);
    Offset pos;
    var tries = 0;
    do {
      if (initial) {
        pos = Offset(
          _rand(80, worldWidth - 80),
          _rand(100, worldHeight - seabedHeight - 60),
        );
      } else {
        final a = _rand(0, math.pi * 2);
        final d = _rand(viewport.longestSide * 0.6 + 80, 1100);
        pos = playerPosition + Offset(math.cos(a), math.sin(a)) * d;
        pos = _clampToWater(pos, 40);
      }
      tries++;
    } while (tries < 10 &&
        ((pos - playerPosition).distance < 220 ||
            (!initial && _isVisible(pos, 40))));

    fishes.add(Fish(type: type, position: pos, heading: _rand(0, math.pi * 2)));
  }

  void _spawnPredator() {
    final phaseIndex = survival.currentPhaseIndex;
    final weights = switch (phaseIndex) {
      0 => {
        PredatorType.greatWhiteShark: 0.5,
        PredatorType.giantJellyfish: 0.35,
        PredatorType.fishingNet: 0.15,
      },
      1 => {
        PredatorType.greatWhiteShark: 0.35,
        PredatorType.bullShark: 0.15,
        PredatorType.orca: 0.1,
        PredatorType.giantJellyfish: 0.25,
        PredatorType.fishingNet: 0.15,
      },
      2 => {
        PredatorType.greatWhiteShark: 0.3,
        PredatorType.bullShark: 0.2,
        PredatorType.orca: 0.2,
        PredatorType.giantJellyfish: 0.18,
        PredatorType.fishingNet: 0.12,
      },
      _ => {
        PredatorType.greatWhiteShark: 0.28,
        PredatorType.bullShark: 0.22,
        PredatorType.orca: 0.28,
        PredatorType.giantJellyfish: 0.12,
        PredatorType.fishingNet: 0.1,
      },
    };
    final type = _weightedPick(weights);

    final spawnDist =
        math.sqrt(
              viewport.width * viewport.width +
                  viewport.height * viewport.height,
            ) /
            2 +
        120;
    Offset? pos;
    for (var i = 0; i < 12; i++) {
      final a = _rand(0, math.pi * 2);
      final candidate = _clampToWater(
        playerPosition + Offset(math.cos(a), math.sin(a)) * spawnDist,
        type.size.x * 0.4,
      );
      if (!_isVisible(candidate, type.size.x * 0.5)) {
        pos = candidate;
        break;
      }
    }
    if (pos == null) return;

    final heading = (playerPosition - pos).direction + _rand(-0.5, 0.5);
    predators.add(Predator(type: type, position: pos, heading: heading));

    // Les requins-bouledogues chassent en duo.
    if (type == PredatorType.bullShark &&
        predators.length < survival.currentPhase.maxPredators) {
      final side = Offset(-math.sin(heading), math.cos(heading)) * 90;
      predators.add(
        Predator(
          type: type,
          position: _clampToWater(pos + side, 40),
          heading: heading + _rand(-0.3, 0.3),
        ),
      );
    }
  }

  void _generateDecor() {
    final r = math.Random(42);
    const step = 40.0;
    final count = (worldWidth / step).ceil() + 1;
    seabedProfile = List.generate(
      count,
      (i) =>
          worldHeight -
          seabedHeight +
          18 * math.sin(i * 0.35) +
          10 * math.sin(i * 0.9 + 1.7) +
          r.nextDouble() * 8,
    );

    const weedColors = [
      Color(0xFF2E7D32),
      Color(0xFF388E3C),
      Color(0xFF1B5E20),
      Color(0xFF558B2F),
    ];
    for (var x = 30.0; x < worldWidth; x += 45 + r.nextDouble() * 90) {
      seaweeds.add(
        Seaweed(
          x,
          60 + r.nextDouble() * 110,
          r.nextDouble() * math.pi * 2,
          weedColors[r.nextInt(weedColors.length)],
        ),
      );
    }
    const rockColors = [
      Color(0xFF37474F),
      Color(0xFF455A64),
      Color(0xFF263238),
    ];
    for (var x = 60.0; x < worldWidth; x += 160 + r.nextDouble() * 260) {
      rocks.add(
        Rock(
          Offset(x, seabedY(x) + 10),
          30 + r.nextDouble() * 50,
          18 + r.nextDouble() * 26,
          rockColors[r.nextInt(rockColors.length)],
        ),
      );
    }
  }

  /// Hauteur du fond marin à l'abscisse [x].
  double seabedY(double x) {
    const step = 40.0;
    final i = (x / step).clamp(0, seabedProfile.length - 2).floor();
    final t = ((x / step) - i).clamp(0.0, 1.0);
    return seabedProfile[i] * (1 - t) + seabedProfile[i + 1] * t;
  }

  // ---------------------------------------------------------------------------
  // Utilitaires
  // ---------------------------------------------------------------------------

  bool _isVisible(Offset p, double margin) {
    return p.dx > camera.dx - margin &&
        p.dx < camera.dx + viewport.width + margin &&
        p.dy > camera.dy - margin &&
        p.dy < camera.dy + viewport.height + margin;
  }

  Offset _clampToWater(Offset p, double margin) => Offset(
    p.dx.clamp(margin, worldWidth - margin),
    p.dy.clamp(
      surfaceMargin + margin * 0.5,
      worldHeight - seabedHeight - margin * 0.5,
    ),
  );

  void _bounceInWorld(
    Offset p,
    void Function(double) setHeading,
    double heading,
    double size,
  ) {
    final m = size * 0.6;
    var dx = math.cos(heading);
    var dy = math.sin(heading);
    var changed = false;
    if ((p.dx < m && dx < 0) || (p.dx > worldWidth - m && dx > 0)) {
      dx = -dx;
      changed = true;
    }
    if ((p.dy < surfaceMargin + m && dy < 0) ||
        (p.dy > worldHeight - seabedHeight - m && dy > 0)) {
      dy = -dy;
      changed = true;
    }
    if (changed) setHeading(math.atan2(dy, dx));
  }

  static T _weightedPick<T>(Map<T, double> weights) {
    final total = weights.values.fold<double>(0, (a, b) => a + b);
    var roll = _rng.nextDouble() * total;
    for (final e in weights.entries) {
      roll -= e.value;
      if (roll <= 0) return e.key;
    }
    return weights.keys.last;
  }

  void _burst(
    Offset at,
    int count,
    Color color, {
    double speed = 120,
    ParticleKind kind = ParticleKind.bubble,
  }) {
    for (var i = 0; i < count; i++) {
      final a = _rand(0, math.pi * 2);
      final v = _rand(speed * 0.3, speed);
      particles.add(
        Particle(
          position: at,
          velocity: Offset(math.cos(a), math.sin(a)) * v,
          life: _rand(0.4, 0.9),
          size: _rand(2, 5),
          color: color,
          kind: kind,
        ),
      );
    }
  }

  static double _rand(double min, double max) =>
      min + _rng.nextDouble() * (max - min);

  static Offset _randomOffset(double r) => Offset(_rand(-r, r), _rand(-r, r));

  static double _normalizeAngle(double a) {
    while (a > math.pi) {
      a -= math.pi * 2;
    }
    while (a < -math.pi) {
      a += math.pi * 2;
    }
    return a;
  }

  static double _rotateTowards(double current, double target, double maxStep) {
    final diff = _normalizeAngle(target - current);
    if (diff.abs() <= maxStep) return target;
    return current + maxStep * diff.sign;
  }

  static double _lerpAngle(double a, double b, double t) =>
      a + _normalizeAngle(b - a) * t;
}
