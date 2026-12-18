import 'package:flutter_test/flutter_test.dart';
import 'package:hammerhead_survival/game/components/player/hammerhead_stats.dart';
import 'package:hammerhead_survival/game/systems/survival_system.dart';
import 'package:hammerhead_survival/game/config/game_config.dart';

void main() {
  group('HammerheadStats', () {
    late HammerheadStats stats;

    setUp(() {
      stats = HammerheadStats();
    });

    tearDown(() {
      stats.onRemove();
    });

    test('T1 - Faim décrémente correctement', () {
      stats.applyHungerDecay(10.0);
      expect(stats.hunger, closeTo(95.0, 0.01));
    });

    test('T2 - Énergie régénère si < max', () {
      // Simuler énergie à 50
      stats.fromJson({
        'health': 100,
        'hunger': 100,
        'energy': 50,
        'isSprinting': false,
      });
      stats.applyEnergyDecay(10.0);
      // Net regen = 0.3 - 0.2 = 0.1/s * 10 = +1
      expect(stats.energy, closeTo(51.0, 0.01));
    });

    test('T3 - Santé baisse si faim = 0', () {
      stats.fromJson({
        'health': 100,
        'hunger': 0,
        'energy': 100,
        'isSprinting': false,
      });
      stats.applyHealthDecayWhenStarving(5.0);
      expect(stats.health, closeTo(95.0, 0.01));
    });

    test('T4 - Sprint consomme énergie/faim', () {
      stats.startSprint();
      stats.applySprintCosts(2.0);
      // Faim: -0.3/s * 2 = -0.6, Énergie: -5/s * 2 = -10
      expect(stats.hunger, closeTo(99.4, 0.01));
      expect(stats.energy, closeTo(90.0, 0.01));
    });

    test('T5 - Sprint auto-désactivé à énergie=0', () {
      stats.fromJson({
        'health': 100,
        'hunger': 100,
        'energy': 1,
        'isSprinting': true,
      });
      stats.applySprintCosts(0.21); // ~0.2s pour vider l'énergie
      stats.update(0.01);
      expect(stats.isSprinting, isFalse);
    });

    test('T6 - Morsure mange poisson → récompenses appliquées', () {
      stats.eatFish(FishType.sardine);
      // Sardine: faim+8, énergie+3
      expect(stats.hunger, closeTo(100.0, 0.01)); // Clampé à max
      expect(stats.energy, closeTo(100.0, 0.01)); // Clampé à max

      // Test avec valeurs non-max
      stats.fromJson({
        'health': 50,
        'hunger': 50,
        'energy': 50,
        'isSprinting': false,
      });
      stats.eatFish(FishType.mackerel);
      // Maquereau: faim+15, énergie+8
      expect(stats.hunger, closeTo(65.0, 0.01));
      expect(stats.energy, closeTo(58.0, 0.01));
    });

    test('T7 - Clamp à max (pas de sur-soin)', () {
      stats.fromJson({
        'health': 95,
        'hunger': 100,
        'energy': 100,
        'isSprinting': false,
      });
      stats.eatFish(FishType.tuna); // Thon: santé+5
      expect(stats.health, closeTo(100.0, 0.01)); // Pas 115
    });

    test('T8 - Prédateur inflige dégâts + invincibilité', () {
      stats.takeDamage(20, PredatorType.greatWhiteShark);
      expect(stats.health, closeTo(80.0, 0.01));
      expect(stats.isInvincible, isTrue);

      // Deuxième collision pendant invincibilité
      stats.takeDamage(20, PredatorType.greatWhiteShark);
      expect(stats.health, closeTo(80.0, 0.01)); // Pas de dégâts
    });

    test('T9 - Mort à santé = 0 → callback onDeath', () {
      bool deathCalled = false;
      stats = HammerheadStats(onDeath: () => deathCalled = true);

      stats.takeDamage(150, PredatorType.greatWhiteShark);
      expect(stats.isDead, isTrue);
      expect(deathCalled, isTrue);
    });

    test('T10 - Pause gèle dt (simulé via update sans apply)', () {
      final initialHunger = stats.hunger;
      final initialEnergy = stats.energy;

      // Simuler pause = ne pas appeler applyHungerDecay/applyEnergyDecay
      stats.update(5.0); // Juste update interne (invincibilité, cooldown)

      expect(stats.hunger, closeTo(initialHunger, 0.01));
      expect(stats.energy, closeTo(initialEnergy, 0.01));
    });

    test('T11 - Reprendre restaure état exact', () {
      stats.fromJson({
        'health': 75.5,
        'hunger': 60.3,
        'energy': 45.8,
        'isSprinting': true,
      });
      stats.startSprint();

      // Vérifier que les notifiers sont synchronisés
      expect(stats.healthNotifier.value, closeTo(75.5, 0.01));
      expect(stats.hungerNotifier.value, closeTo(60.3, 0.01));
      expect(stats.energyNotifier.value, closeTo(45.8, 0.01));
      expect(stats.isSprintingNotifier.value, isTrue);
    });

    test('T12 - Bite cooldown empêche spam', () {
      expect(stats.canBite, isTrue);
      stats.bite();
      expect(stats.canBite, isFalse);
      stats.update(0.3); // Moins que cooldown 0.5s
      expect(stats.canBite, isFalse);
      stats.update(0.3); // Total 0.6s > 0.5s
      expect(stats.canBite, isTrue);
    });

    test('T13 - Reset remet tout à zéro', () {
      stats.fromJson({
        'health': 50,
        'hunger': 30,
        'energy': 20,
        'isSprinting': true,
      });
      stats.startSprint();
      stats.takeDamage(30, PredatorType.orca);

      stats.reset();

      expect(stats.health, GameConfig.maxHealth);
      expect(stats.hunger, GameConfig.maxHunger);
      expect(stats.energy, GameConfig.maxEnergy);
      expect(stats.isSprinting, isFalse);
      expect(stats.isInvincible, isFalse);
    });

    test('T14 - Sérialisation JSON conserve valeurs', () {
      stats.fromJson({
        'health': 77.7,
        'hunger': 55.5,
        'energy': 33.3,
        'isSprinting': true,
      });
      final json = stats.toJson();

      expect(json['health'], 77.7);
      expect(json['hunger'], 55.5);
      expect(json['energy'], 33.3);
      expect(json['isSprinting'], true);
    });
  });

  group('SurvivalSystem', () {
    late HammerheadStats stats;
    late SurvivalSystem system;

    setUp(() {
      stats = HammerheadStats();
      system = SurvivalSystem(stats: stats, config: GameConfig());
    });

    tearDown(() {
      stats.onRemove();
    });

    test('Difficulté progresse avec le temps', () {
      // Test phase progression by directly manipulating elapsedTime via reflection
      // or by using a stats mock that doesn't die
      // For now, test phase logic directly with small time steps and reset

      // Phase 0: 0-60s
      system.update(30.0);
      expect(system.currentPhase.startTime, 0);

      // Phase 1: 60-180s
      system.update(40.0); // Total 70s
      expect(system.currentPhase.startTime, 60);
      expect(system.currentPhase.predatorSpawnMultiplier, 1.2);

      // Phase 2: 180-300s - reset to avoid death from hunger
      system.reset();
      system.update(190.0); // Total 190s
      expect(system.currentPhase.startTime, 180);
      expect(system.currentPhase.predatorSpawnMultiplier, 1.5);

      // Phase 3: 300s+
      system.reset();
      system.update(310.0); // Total 310s
      expect(system.currentPhase.startTime, 300);
      expect(system.currentPhase.predatorSpawnMultiplier, 2.0);
    });

    test('Calcul score inclut bonus survie', () {
      system.update(100.0); // 100s survie
      final score = system.calculateScore(
        fishEatenScore: 500,
        predatorAvoidedCount: 5,
        sprintDurationTotal: 30.0,
        isVictory: false,
      );

      // 500 + 5*5 + 30*2 + 100*1 = 500 + 25 + 60 + 100 = 685
      expect(score, 685);
    });

    test('Victoire double le score', () {
      system.update(600.0); // 10 min = victoire
      expect(system.checkVictory(), isTrue);

      final score = system.calculateScore(
        fishEatenScore: 1000,
        predatorAvoidedCount: 10,
        sprintDurationTotal: 60.0,
        isVictory: true,
      );

      // Base: 1000 + 50 + 120 + 600 = 1770
      // Victory: 1770 * 2 = 3540
      expect(score, 3540);
    });

    test('Reset remet temps et phase à zéro', () {
      system.update(200.0);
      system.reset();

      expect(system.elapsedTime, 0.0);
      expect(system.currentPhase.startTime, 0);
      expect(stats.health, GameConfig.maxHealth);
    });
  });
}
