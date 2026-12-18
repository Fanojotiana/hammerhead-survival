import 'package:flutter_test/flutter_test.dart';
import 'package:hammerhead_survival/game/components/player/hammerhead_stats.dart';
import 'package:hammerhead_survival/game/config/game_config.dart';

void main() {
  group('Collision Logic (unit)', () {
    late HammerheadStats stats;

    setUp(() {
      stats = HammerheadStats();
    });

    tearDown(() {
      stats.onRemove();
    });

    test('Invincibilité bloque dégâts pendant 0.8s', () {
      stats.takeDamage(20, PredatorType.greatWhiteShark);
      expect(stats.health, 80);
      expect(stats.isInvincible, true);

      // Tentative de dégâts immédiate
      stats.takeDamage(20, PredatorType.greatWhiteShark);
      expect(stats.health, 80); // Pas de dégâts

      // Avancer le temps de 0.8s
      stats.update(0.81);
      expect(stats.isInvincible, false);

      // Maintenant les dégâts passent
      stats.takeDamage(20, PredatorType.greatWhiteShark);
      expect(stats.health, 60);
    });

    test('Dégâts différents par type de prédateur', () {
      stats.takeDamage(
        GameConfig.predatorStats[PredatorType.greatWhiteShark]!.damage,
        PredatorType.greatWhiteShark,
      );
      expect(stats.health, 100 - 20);

      stats.reset();
      stats.update(1.0); // Clear invincibility

      stats.takeDamage(
        GameConfig.predatorStats[PredatorType.orca]!.damage,
        PredatorType.orca,
      );
      expect(stats.health, 100 - 30);

      stats.reset();
      stats.update(1.0);

      stats.takeDamage(
        GameConfig.predatorStats[PredatorType.giantJellyfish]!.damage,
        PredatorType.giantJellyfish,
      );
      expect(stats.health, 100 - 10);

      stats.reset();
      stats.update(1.0);

      stats.takeDamage(
        GameConfig.predatorStats[PredatorType.fishingNet]!.damage,
        PredatorType.fishingNet,
      );
      expect(stats.health, 100 - 15);
    });

    test('Morsure consomme faim et énergie', () {
      final initialHunger = stats.hunger;
      final initialEnergy = stats.energy;

      stats.bite();

      expect(stats.hunger, initialHunger - GameConfig.biteHungerCost);
      expect(stats.energy, initialEnergy - GameConfig.biteEnergyCost);
      expect(stats.canBite, false);
    });

    test('Sprint nécessite énergie ≥ 20', () {
      stats.fromJson({
        'health': 100,
        'hunger': 100,
        'energy': 15,
        'isSprinting': false,
      });
      expect(stats.canSprint, false);

      stats.startSprint();
      expect(stats.isSprinting, false);

      stats.fromJson({
        'health': 100,
        'hunger': 100,
        'energy': 25,
        'isSprinting': false,
      });
      expect(stats.canSprint, true);

      stats.startSprint();
      expect(stats.isSprinting, true);
    });

    test('Sprint s\'arrête auto à énergie = 0', () {
      stats.fromJson({
        'health': 100,
        'hunger': 100,
        'energy': 5,
        'isSprinting': true,
      });

      // Simuler 1s de sprint (coût 5/s)
      stats.applySprintCosts(1.0);
      stats.update(0.01);

      expect(stats.energy, 0);
      expect(stats.isSprinting, false);
    });

    test('Faim à 0 cause dégâts santé', () {
      stats.fromJson({
        'health': 100,
        'hunger': 0,
        'energy': 100,
        'isSprinting': false,
      });

      stats.applyHealthDecayWhenStarving(5.0);
      expect(stats.health, 95);

      stats.applyHealthDecayWhenStarving(5.0);
      expect(stats.health, 90);
    });

    test('Manger poisson applique récompenses correctes par type', () {
      // Sardine
      stats.fromJson({
        'health': 50,
        'hunger': 50,
        'energy': 50,
        'isSprinting': false,
      });
      stats.eatFish(FishType.sardine);
      expect(stats.hunger, 58); // +8
      expect(stats.energy, 53); // +3
      expect(stats.health, 50); // +0

      // Maquereau
      stats.reset();
      stats.fromJson({
        'health': 50,
        'hunger': 50,
        'energy': 50,
        'isSprinting': false,
      });
      stats.eatFish(FishType.mackerel);
      expect(stats.hunger, 65); // +15
      expect(stats.energy, 58); // +8

      // Thon
      stats.reset();
      stats.fromJson({
        'health': 50,
        'hunger': 50,
        'energy': 50,
        'isSprinting': false,
      });
      stats.eatFish(FishType.tuna);
      expect(stats.health, 55); // +5
      expect(stats.hunger, 75); // +25
      expect(stats.energy, 65); // +15

      // Poisson doré
      stats.reset();
      stats.fromJson({
        'health': 50,
        'hunger': 50,
        'energy': 50,
        'isSprinting': false,
      });
      stats.eatFish(FishType.goldenFish);
      expect(stats.health, 65); // +15 (clamp to 100)
      expect(stats.hunger, 90); // +40
      expect(stats.energy, 80); // +30
    });

    test('Récompenses clampées au max', () {
      stats.fromJson({
        'health': 95,
        'hunger': 95,
        'energy': 95,
        'isSprinting': false,
      });
      stats.eatFish(FishType.goldenFish); // +15/+40/+30

      expect(stats.health, 100);
      expect(stats.hunger, 100);
      expect(stats.energy, 100);
    });

    test('Callback onEatFish appelé avec bon type', () {
      FishType? eatenType;
      stats = HammerheadStats(onEatFish: (type) => eatenType = type);

      stats.eatFish(FishType.tuna);
      expect(eatenType, FishType.tuna);
    });

    test('Callback onPredatorHit appelé avec bon type', () {
      PredatorType? hitType;
      stats = HammerheadStats(onPredatorHit: (type) => hitType = type);

      stats.takeDamage(20, PredatorType.orca);
      expect(hitType, PredatorType.orca);
    });

    test('Callback onDeath appelé à la mort', () {
      bool deathCalled = false;
      stats = HammerheadStats(onDeath: () => deathCalled = true);

      stats.takeDamage(150, PredatorType.greatWhiteShark);
      expect(deathCalled, true);
    });
  });
}
