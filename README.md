# Hammerhead Survival

Jeu de survie mobile (Flutter) : incarnez un requin-marteau, mangez des poissons,
fuyez les prédateurs et survivez 10 minutes dans l'océan.

## Lancer

```bash
flutter pub get
flutter run
flutter test
```

## Gameplay

Le jeu se joue en **mode paysage**.

### Requins jouables

| Espèce | Profil | Capacité |
|---|---|---|
| Requin-marteau | Équilibré | Électro-sens : flèches vers les poissons dorés et la nourriture hors écran |
| Requin-scie | Chasseur | Rostre-scie : portée ×1,6, jusqu'à 3 poissons par morsure |
| Requin mako | Sprinteur | Vitesse ×1,22, sprint −30 % d'énergie, mais faim ×1,3 |
| Requin-tigre | Tank | Dégâts reçus −35 %, régénère la vie quand il est nourri, plus lent |

### Règles

- **Joystick** : déplacement (analogique).
- **Mordre** : mange le poisson devant la gueule (cooldown 0,5 s).
- **Sprint** (maintenir) : vitesse ×1,8, consomme de l'énergie (min. 20 pour démarrer).
- **Faim** : baisse en continu ; à 0, la santé diminue.
- **Dangers** : requin blanc, requin-bouledogue (chasse en duo, phase 2+) et orque poursuivent ; méduse géante et filet de pêche dérivent (le filet ralentit).
- **Difficulté** : 4 phases (0, 60, 180, 300 s) avec plus de prédateurs, plus rapides.
- **Score** : poissons + 5/esquive + 2/s de sprint + 1/s de survie, ×2 en cas de victoire.

## Structure

```
lib/
  game/
    config/game_config.dart          # règles et équilibrage
    components/player/hammerhead_stats.dart
    systems/survival_system.dart     # temps, phases, score
    hammerhead_world.dart            # simulation (entités, IA, collisions, caméra)
    rendering/                       # dessin vectoriel (CustomPainter)
  screens/                           # accueil, jeu, options, pause, fin de partie
  widgets/                           # joystick, boutons d'action, barres de stats
  services/                          # stockage (shared_preferences), audio (à venir)
```

Les graphismes sont entièrement dessinés en code : aucun asset image n'est requis.
L'audio n'est pas encore implémenté (`AudioService` est un stub).
