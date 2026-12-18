import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hammerhead_survival/game/config/game_config.dart';
import 'package:hammerhead_survival/game/config/shark_species.dart';
import 'package:hammerhead_survival/game/hammerhead_world.dart';

void main() {
  group('HammerheadWorld', () {
    late HammerheadWorld world;
    GameEndData? end;

    setUp(() {
      end = null;
      world = HammerheadWorld(onGameEnd: (d) => end = d)
        ..setViewport(const Size(400, 800));
    });

    tearDown(() => world.dispose());

    test('Démarre en état ready avec des poissons', () {
      expect(world.state, GameState.ready);
      expect(world.fishes, isNotEmpty);
      world.update(1);
      expect(world.survival.elapsedTime, 0, reason: 'pas de temps avant start');
    });

    test('Le joueur se déplace selon le joystick', () {
      world.start();
      final x0 = world.playerPosition.dx;
      world.setInput(const Offset(1, 0));
      for (var i = 0; i < 60; i++) {
        world.update(1 / 60);
      }
      expect(world.playerPosition.dx, greaterThan(x0 + 50));
    });

    test('Morsure mange un poisson devant la gueule', () {
      world.start();
      world.fishes
        ..clear()
        ..add(
          Fish(type: FishType.tuna, position: world.mouthPosition, heading: 0),
        );
      world.stats.fromJson({
        'health': 100,
        'hunger': 50,
        'energy': 50,
        'isSprinting': false,
      });
      world.bite();
      expect(world.fishEaten, 1);
      expect(world.fishScore, GameConfig.fishRewards[FishType.tuna]!.score);
      expect(world.stats.hunger, greaterThan(70));
    });

    test('Collision prédateur inflige des dégâts', () {
      world.start();
      world.predators
        ..clear()
        ..add(
          Predator(
            type: PredatorType.giantJellyfish,
            position: world.playerPosition,
            heading: 0,
          ),
        );
      world.update(1 / 60);
      expect(world.stats.health, lessThan(GameConfig.maxHealth));
      expect(world.stats.isInvincible, isTrue);
    });

    test('La mort termine la partie et transmet le résultat', () {
      world.start();
      world.stats.fromJson({
        'health': 5,
        'hunger': 100,
        'energy': 100,
        'isSprinting': false,
      });
      world.predators
        ..clear()
        ..add(
          Predator(
            type: PredatorType.fishingNet,
            position: world.playerPosition,
            heading: 0,
          ),
        );
      world.update(1 / 60);
      expect(world.state, GameState.gameOver);
      expect(end, isNotNull);
      expect(end!.cause, GameResultCause.trap);
      expect(end!.isVictory, isFalse);
    });

    test('Simulation longue stable (pas d\'exception, entités bornées)', () {
      world.start();
      world.setInput(const Offset(0.7, 0.3));
      for (var i = 0; i < 60 * 120 && world.isPlaying; i++) {
        if (i % 30 == 0) world.bite();
        world.update(1 / 60);
        for (final p in world.predators) {
          expect(p.position.dx, inInclusiveRange(0, GameConfig.worldWidth));
          expect(p.position.dy, inInclusiveRange(0, GameConfig.worldHeight));
        }
      }
      expect(world.particles.length, lessThanOrEqualTo(350));
      expect(world.fishes.length, greaterThan(5));
    });

    test('Pause gèle la simulation', () {
      world.start();
      world.update(1);
      world.pause();
      final t = world.survival.elapsedTime;
      world.update(1);
      expect(world.survival.elapsedTime, t);
      world.resume();
      world.update(0.02);
      expect(world.survival.elapsedTime, greaterThan(t));
    });

    test('Reset relance une partie propre', () {
      world.start();
      world.update(0.5);
      world.reset();
      expect(world.state, GameState.ready);
      expect(world.fishEaten, 0);
      expect(world.stats.health, GameConfig.maxHealth);
    });
  });

  group('Espèces', () {
    HammerheadWorld make(SharkSpecies s) => HammerheadWorld(species: s)
      ..setViewport(const Size(800, 400))
      ..start();

    test("Requin-scie attrape jusqu'à 3 poissons par morsure", () {
      final w = make(SharkSpecies.sawshark);
      w.fishes
        ..clear()
        ..addAll([
          for (var i = 0; i < 4; i++)
            Fish(
              type: FishType.sardine,
              position: w.mouthPosition + Offset(0, i * 8.0),
              heading: 0,
            ),
        ]);
      w.bite();
      expect(w.fishEaten, 3);
      w.dispose();
    });

    test("Requin-marteau n'en attrape qu'un", () {
      final w = make(SharkSpecies.hammerhead);
      w.fishes
        ..clear()
        ..addAll([
          for (var i = 0; i < 3; i++)
            Fish(
              type: FishType.sardine,
              position: w.mouthPosition + Offset(0, i * 6.0),
              heading: 0,
            ),
        ]);
      w.bite();
      expect(w.fishEaten, 1);
      w.dispose();
    });

    test('Requin-tigre encaisse moins de dégâts', () {
      final w = make(SharkSpecies.tiger);
      w.stats.takeDamage(20, PredatorType.greatWhiteShark);
      expect(w.stats.health, closeTo(100 - 20 * 0.65, 0.01));
      w.dispose();
    });

    test('Requin-tigre régénère quand il est nourri', () {
      final w = make(SharkSpecies.tiger);
      w.stats.fromJson({
        'health': 50,
        'hunger': 100,
        'energy': 100,
        'isSprinting': false,
      });
      for (var i = 0; i < 60; i++) {
        w.update(1 / 60);
      }
      expect(w.stats.health, greaterThan(50));
      w.dispose();
    });

    test('Mako plus rapide que le requin-marteau', () {
      double distance(SharkSpecies s) {
        final w = make(s)..setInput(const Offset(1, 0));
        final x0 = w.playerPosition.dx;
        for (var i = 0; i < 60; i++) {
          w.update(1 / 60);
        }
        final d = w.playerPosition.dx - x0;
        w.dispose();
        return d;
      }

      expect(
        distance(SharkSpecies.mako),
        greaterThan(distance(SharkSpecies.hammerhead)),
      );
    });

    test('Les requins-bouledogues apparaissent et chassent', () {
      final w = make(SharkSpecies.hammerhead);
      w.predators
        ..clear()
        ..add(
          Predator(
            type: PredatorType.bullShark,
            position: w.playerPosition + const Offset(250, 0),
            heading: 3.14,
          ),
        );
      for (var i = 0; i < 30; i++) {
        w.update(1 / 60);
      }
      expect(w.predators.first.isChasing, isTrue);
      w.dispose();
    });
  });
}
