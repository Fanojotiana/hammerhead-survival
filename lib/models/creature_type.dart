import '../game/config/game_config.dart';

import 'package:vector_math/vector_math.dart';

extension FishTypeExtension on FishType {
  String get displayName {
    switch (this) {
      case FishType.sardine:
        return 'Sardine';
      case FishType.mackerel:
        return 'Maquereau';
      case FishType.tuna:
        return 'Thon';
      case FishType.goldenFish:
        return 'Poisson Doré';
    }
  }

  String get spritePath {
    switch (this) {
      case FishType.sardine:
        return 'creatures/fish_sardine.png';
      case FishType.mackerel:
        return 'creatures/fish_mackerel.png';
      case FishType.tuna:
        return 'creatures/fish_tuna.png';
      case FishType.goldenFish:
        return 'creatures/fish_golden.png';
    }
  }

  Vector2 get size {
    switch (this) {
      case FishType.sardine:
        return Vector2.all(32);
      case FishType.mackerel:
        return Vector2.all(48);
      case FishType.tuna:
        return Vector2.all(72);
      case FishType.goldenFish:
        return Vector2.all(64);
    }
  }

  int get baseScore => GameConfig.fishRewards[this]!.score;
}

extension PredatorTypeExtension on PredatorType {
  String get displayName {
    switch (this) {
      case PredatorType.greatWhiteShark:
        return 'Grand Requin Blanc';
      case PredatorType.orca:
        return 'Orque';
      case PredatorType.giantJellyfish:
        return 'Méduse Géante';
      case PredatorType.fishingNet:
        return 'Filet de Pêche';
      case PredatorType.bullShark:
        return 'Requin-bouledogue';
    }
  }

  String get spritePath {
    switch (this) {
      case PredatorType.greatWhiteShark:
        return 'creatures/predator_shark.png';
      case PredatorType.orca:
        return 'creatures/predator_orca.png';
      case PredatorType.giantJellyfish:
        return 'creatures/predator_jellyfish.png';
      case PredatorType.fishingNet:
        return 'creatures/trap_net.png';
      case PredatorType.bullShark:
        return 'creatures/predator_bull_shark.png';
    }
  }

  Vector2 get size {
    switch (this) {
      case PredatorType.greatWhiteShark:
        return Vector2.all(120);
      case PredatorType.orca:
        return Vector2.all(140);
      case PredatorType.giantJellyfish:
        return Vector2.all(80);
      case PredatorType.fishingNet:
        return Vector2.all(100);
      case PredatorType.bullShark:
        return Vector2.all(96);
    }
  }
}
