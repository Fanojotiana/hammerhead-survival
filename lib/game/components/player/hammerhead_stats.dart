import 'package:flutter/foundation.dart';

import '../../config/game_config.dart';

/// État vital du requin-marteau : santé, faim, énergie, sprint, morsure.
///
/// Classe pure (sans rendu) afin d'être testable unitairement.
class HammerheadStats {
  final void Function(FishType type)? onEatFish;
  final void Function(PredatorType type)? onPredatorHit;
  final VoidCallback? onDeath;

  final ValueNotifier<double> healthNotifier = ValueNotifier(
    GameConfig.maxHealth,
  );
  final ValueNotifier<double> hungerNotifier = ValueNotifier(
    GameConfig.maxHunger,
  );
  final ValueNotifier<double> energyNotifier = ValueNotifier(
    GameConfig.maxEnergy,
  );
  final ValueNotifier<bool> isSprintingNotifier = ValueNotifier(false);

  double _health = GameConfig.maxHealth;
  double _hunger = GameConfig.maxHunger;
  double _energy = GameConfig.maxEnergy;
  bool _isSprinting = false;
  bool _isDead = false;
  double _invincibilityTimer = 0;
  double _biteCooldownTimer = 0;
  GameResultCause? _deathCause;

  // Modificateurs d'espèce (1 = requin-marteau de base).
  double damageMultiplier = 1;
  double hungerMultiplier = 1;
  double sprintCostMultiplier = 1;

  /// PV regagnés par seconde quand la faim dépasse 60 %.
  double regenWhenFed = 0;

  HammerheadStats({this.onEatFish, this.onPredatorHit, this.onDeath});

  double get health => _health;
  double get hunger => _hunger;
  double get energy => _energy;
  bool get isSprinting => _isSprinting;
  bool get isDead => _isDead;
  bool get isInvincible => _invincibilityTimer > 0;
  bool get canBite => !_isDead && _biteCooldownTimer <= 0;
  bool get canSprint => !_isDead && _energy >= GameConfig.sprintMinEnergy;
  GameResultCause? get deathCause => _deathCause;

  /// Progression du cooldown de morsure (0 = prêt, 1 = vient de mordre).
  double get biteCooldownProgress =>
      (_biteCooldownTimer / GameConfig.biteCooldown).clamp(0.0, 1.0);

  // ---------------------------------------------------------------------------
  // Boucle
  // ---------------------------------------------------------------------------

  /// Met à jour les minuteries internes (invincibilité, cooldown, sprint).
  void update(double dt) {
    if (_invincibilityTimer > 0) {
      _invincibilityTimer = (_invincibilityTimer - dt).clamp(
        0.0,
        double.infinity,
      );
    }
    if (_biteCooldownTimer > 0) {
      _biteCooldownTimer = (_biteCooldownTimer - dt).clamp(
        0.0,
        double.infinity,
      );
    }
    if (_isSprinting && _energy <= 0) {
      stopSprint();
    }
  }

  void applyHungerDecay(double dt) {
    if (_isDead) return;
    _setHunger(_hunger - GameConfig.hungerDecayRate * hungerMultiplier * dt);
  }

  void applyEnergyDecay(double dt) {
    if (_isDead) return;
    var delta = -GameConfig.energyDecayRate * dt;
    if (_energy < GameConfig.maxEnergy && !_isSprinting) {
      delta += GameConfig.energyRegenRate * dt;
    }
    _setEnergy(_energy + delta);
  }

  void applyHealthDecayWhenStarving(double dt) {
    if (_isDead || _hunger > 0) return;
    _setHealth(_health - GameConfig.starvationDamageRate * dt);
    if (_health <= 0) _die(GameResultCause.starvation);
  }

  /// Régénération passive (requin-tigre).
  void applyRegen(double dt) {
    if (_isDead || regenWhenFed <= 0) return;
    if (_hunger > GameConfig.maxHunger * 0.6 &&
        _health < GameConfig.maxHealth) {
      _setHealth(_health + regenWhenFed * dt);
    }
  }

  void applySprintCosts(double dt) {
    if (_isDead || !_isSprinting) return;
    _setEnergy(
      _energy - GameConfig.sprintEnergyCost * sprintCostMultiplier * dt,
    );
    _setHunger(_hunger - GameConfig.sprintHungerCost * dt);
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  void startSprint() {
    if (_isSprinting) return;
    if (!canSprint) return;
    _isSprinting = true;
    isSprintingNotifier.value = true;
  }

  void stopSprint() {
    if (!_isSprinting) return;
    _isSprinting = false;
    isSprintingNotifier.value = false;
  }

  /// Déclenche une morsure. Retourne `false` si elle est en cooldown.
  bool bite() {
    if (!canBite) return false;
    _biteCooldownTimer = GameConfig.biteCooldown;
    _setHunger(_hunger - GameConfig.biteHungerCost);
    _setEnergy(_energy - GameConfig.biteEnergyCost);
    return true;
  }

  void eatFish(FishType type) {
    if (_isDead) return;
    final reward = GameConfig.fishRewards[type]!;
    _setHealth(_health + reward.health);
    _setHunger(_hunger + reward.hunger);
    _setEnergy(_energy + reward.energy);
    onEatFish?.call(type);
  }

  /// Inflige des dégâts. Retourne `true` si les dégâts ont été appliqués.
  bool takeDamage(double amount, PredatorType source) {
    if (_isDead || isInvincible) return false;
    _setHealth(_health - amount * damageMultiplier);
    _invincibilityTimer = GameConfig.invincibilityDuration;
    onPredatorHit?.call(source);
    if (_health <= 0) {
      _die(
        source == PredatorType.fishingNet
            ? GameResultCause.trap
            : GameResultCause.predator,
      );
    }
    return true;
  }

  void reset() {
    _isDead = false;
    _deathCause = null;
    _invincibilityTimer = 0;
    _biteCooldownTimer = 0;
    _setHealth(GameConfig.maxHealth);
    _setHunger(GameConfig.maxHunger);
    _setEnergy(GameConfig.maxEnergy);
    stopSprint();
  }

  /// Libère les notifiers.
  void onRemove() {
    healthNotifier.dispose();
    hungerNotifier.dispose();
    energyNotifier.dispose();
    isSprintingNotifier.dispose();
  }

  // ---------------------------------------------------------------------------
  // Sérialisation
  // ---------------------------------------------------------------------------

  Map<String, dynamic> toJson() => {
    'health': _health,
    'hunger': _hunger,
    'energy': _energy,
    'isSprinting': _isSprinting,
  };

  void fromJson(Map<String, dynamic> json) {
    _setHealth((json['health'] as num).toDouble());
    _setHunger((json['hunger'] as num).toDouble());
    _setEnergy((json['energy'] as num).toDouble());
    _isSprinting = json['isSprinting'] as bool? ?? false;
    isSprintingNotifier.value = _isSprinting;
    _isDead = _health <= 0;
  }

  // ---------------------------------------------------------------------------
  // Internes
  // ---------------------------------------------------------------------------

  void _die(GameResultCause cause) {
    if (_isDead) return;
    _isDead = true;
    _deathCause = cause;
    stopSprint();
    onDeath?.call();
  }

  void _setHealth(double v) {
    _health = v.clamp(0.0, GameConfig.maxHealth);
    healthNotifier.value = _health;
  }

  void _setHunger(double v) {
    _hunger = v.clamp(0.0, GameConfig.maxHunger);
    hungerNotifier.value = _hunger;
  }

  void _setEnergy(double v) {
    _energy = v.clamp(0.0, GameConfig.maxEnergy);
    energyNotifier.value = _energy;
  }
}
