import 'package:flutter/animation.dart';

// Clés pour SharedPreferences
class PrefKeys {
  static const String highScore = 'high_score';
  static const String bgmVolume = 'bgm_volume';
  static const String sfxVolume = 'sfx_volume';
  static const String isMuted = 'is_muted';
  static const String lastScore = 'last_score';
  static const String totalPlayTime = 'total_play_time';
  static const String totalFishEaten = 'total_fish_eaten';
  static const String firstLaunch = 'first_launch';
  static const String tutorialSeen = 'tutorial_seen';
}

// Tags de collision pour Flame
class CollisionTags {
  static const String player = 'player';
  static const String fish = 'fish';
  static const String predator = 'predator';
  static const String trap = 'trap';
  static const String boundary = 'boundary';
}

// Chemins d'assets (structure attendue)
class AssetPaths {
  static const String player = 'assets/images/player/';
  static const String creatures = 'assets/images/creatures/';
  static const String background = 'assets/images/background/';
  static const String ui = 'assets/images/ui/';
  static const String audio = 'assets/audio/';
  static const String fonts = 'assets/fonts/';
}

// Configuration de debug
class DebugConfig {
  static const bool showHitboxes = false;
  static const bool showFPS = false;
  static const bool enableCheats = false;
  static const double timeScale = 1.0;
}

// Constantes d'animation
class AnimationConfig {
  static const Duration short = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration long = Duration(milliseconds: 500);
  static const Curve defaultCurve = Curves.easeOutCubic;
  static const Curve bounceCurve = Curves.elasticOut;
}

// Tailles d'écran de référence
class ScreenSize {
  static const double minWidth = 320;
  static const double minHeight = 568;
  static const double maxWidth = 480;
  static const double maxHeight = 854;
}

// Z-index pour les couches de rendu
class RenderLayers {
  static const int background = 0;
  static const int world = 10;
  static const int creatures = 20;
  static const int player = 30;
  static const int effects = 40;
  static const int ui = 100;
  static const int hud = 110;
  static const int overlays = 200;
}
