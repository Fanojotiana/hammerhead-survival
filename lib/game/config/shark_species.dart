import 'dart:ui';

/// Espèces de requins jouables.
enum SharkSpecies {
  hammerhead(
    label: 'Requin-marteau',
    tagline: 'L\'équilibré',
    ability: 'Électro-sens',
    abilityText: 'Détecte les poissons hors de l\'écran : des flèches indiquent les poissons dorés et la nourriture la plus proche.',
    color: Color(0xFF8093A8),
    length: 84,
    speed: 1.0,
    damageTaken: 1.0,
    hungerRate: 1.0,
    sprintCost: 1.0,
    biteReach: 1.0,
    maxBiteTargets: 1,
    regenWhenFed: 0,
  ),
  sawshark(
    label: 'Requin-scie',
    tagline: 'Le chasseur',
    ability: 'Rostre-scie',
    abilityText: 'Son long museau dentelé frappe plus loin et peut attraper jusqu\'à 3 poissons d\'un seul coup.',
    color: Color(0xFFB49A74),
    length: 100,
    speed: 0.95,
    damageTaken: 1.1,
    hungerRate: 1.05,
    sprintCost: 1.0,
    biteReach: 1.6,
    maxBiteTargets: 3,
    regenWhenFed: 0,
  ),
  mako(
    label: 'Requin mako',
    tagline: 'Le sprinteur',
    ability: 'Torpille',
    abilityText: 'Le requin le plus rapide de l\'océan. Le sprint coûte 30 % d\'énergie en moins, mais il a toujours faim.',
    color: Color(0xFF3F6FB0),
    length: 86,
    speed: 1.22,
    damageTaken: 1.15,
    hungerRate: 1.3,
    sprintCost: 0.7,
    biteReach: 1.0,
    maxBiteTargets: 1,
    regenWhenFed: 0,
  ),
  tiger(
    label: 'Requin-tigre',
    tagline: 'Le tank',
    ability: 'Cuir épais',
    abilityText: 'Encaisse 35 % de dégâts en moins et régénère sa vie quand il est bien nourri. Plus lent.',
    color: Color(0xFF8C8270),
    length: 98,
    speed: 0.88,
    damageTaken: 0.65,
    hungerRate: 0.9,
    sprintCost: 1.1,
    biteReach: 1.1,
    maxBiteTargets: 1,
    regenWhenFed: 0.6,
  );

  const SharkSpecies({
    required this.label,
    required this.tagline,
    required this.ability,
    required this.abilityText,
    required this.color,
    required this.length,
    required this.speed,
    required this.damageTaken,
    required this.hungerRate,
    required this.sprintCost,
    required this.biteReach,
    required this.maxBiteTargets,
    required this.regenWhenFed,
  });

  final String label;
  final String tagline;
  final String ability;
  final String abilityText;
  final Color color;

  /// Longueur dessinée (px).
  final double length;

  /// Multiplicateur de vitesse de nage.
  final double speed;

  /// Multiplicateur des dégâts reçus.
  final double damageTaken;

  /// Multiplicateur de la perte de faim.
  final double hungerRate;

  /// Multiplicateur du coût en énergie du sprint.
  final double sprintCost;

  /// Multiplicateur de la portée de morsure.
  final double biteReach;

  /// Nombre de poissons attrapés par morsure.
  final int maxBiteTargets;

  /// Points de vie regagnés par seconde quand la faim > 60 %.
  final double regenWhenFed;

  /// Distance entre le centre du corps et la gueule.
  double get mouthOffset => switch (this) {
    SharkSpecies.sawshark => 52,
    _ => length * 0.48,
  };

  /// Valeurs normalisées (0..1) pour les jauges de l'écran de sélection.
  double get speedRating => ((speed - 0.8) / 0.45).clamp(0.1, 1.0);
  double get toughnessRating => ((1.3 - damageTaken) / 0.7).clamp(0.1, 1.0);
  double get enduranceRating =>
      ((1.5 - (hungerRate + sprintCost) / 2) / 0.7).clamp(0.1, 1.0);
  double get biteRating =>
      ((biteReach * maxBiteTargets.clamp(1, 2) - 0.6) / 2.6).clamp(0.1, 1.0);

  static SharkSpecies fromName(String? name) => SharkSpecies.values.firstWhere(
    (s) => s.name == name,
    orElse: () => SharkSpecies.hammerhead,
  );
}
