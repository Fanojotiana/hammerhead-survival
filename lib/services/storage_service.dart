import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _highScoreKey = 'high_score';
  static const String _bgmVolumeKey = 'bgm_volume';
  static const String _sfxVolumeKey = 'sfx_volume';
  static const String _isMutedKey = 'is_muted';
  static const String _lastScoreKey = 'last_score';
  static const String _totalPlayTimeKey = 'total_play_time';
  static const String _totalFishEatenKey = 'total_fish_eaten';
  static const String _gamesPlayedKey = 'games_played';
  static const String _vibrationKey = 'vibration';
  static const String _joystickLeftKey = 'joystick_left';
  static const String _showFpsKey = 'show_fps';
  static const String _tutorialSeenKey = 'tutorial_seen';
  static const String _selectedSharkKey = 'selected_shark';

  late SharedPreferences _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // High Score
  int getHighScore() => _prefs.getInt(_highScoreKey) ?? 0;

  Future<void> setHighScore(int score) async {
    final current = getHighScore();
    if (score > current) {
      await _prefs.setInt(_highScoreKey, score);
    }
  }

  // Audio Settings
  double getBGMVolume() => _prefs.getDouble(_bgmVolumeKey) ?? 0.5;

  Future<void> setBGMVolume(double volume) async {
    await _prefs.setDouble(_bgmVolumeKey, volume.clamp(0.0, 1.0));
  }

  double getSFXVolume() => _prefs.getDouble(_sfxVolumeKey) ?? 0.7;

  Future<void> setSFXVolume(double volume) async {
    await _prefs.setDouble(_sfxVolumeKey, volume.clamp(0.0, 1.0));
  }

  bool getIsMuted() => _prefs.getBool(_isMutedKey) ?? false;

  Future<void> setIsMuted(bool muted) async {
    await _prefs.setBool(_isMutedKey, muted);
  }

  // Game Stats
  int getLastScore() => _prefs.getInt(_lastScoreKey) ?? 0;

  Future<void> setLastScore(int score) async {
    await _prefs.setInt(_lastScoreKey, score);
  }

  int getTotalPlayTime() => _prefs.getInt(_totalPlayTimeKey) ?? 0;

  Future<void> addPlayTime(int seconds) async {
    await _prefs.setInt(_totalPlayTimeKey, getTotalPlayTime() + seconds);
  }

  int getTotalFishEaten() => _prefs.getInt(_totalFishEatenKey) ?? 0;

  Future<void> addFishEaten(int count) async {
    await _prefs.setInt(_totalFishEatenKey, getTotalFishEaten() + count);
  }

  int getGamesPlayed() => _prefs.getInt(_gamesPlayedKey) ?? 0;

  Future<void> incrementGamesPlayed() async {
    await _prefs.setInt(_gamesPlayedKey, getGamesPlayed() + 1);
  }

  // Gameplay settings
  bool getVibration() => _prefs.getBool(_vibrationKey) ?? true;

  Future<void> setVibration(bool enabled) async {
    await _prefs.setBool(_vibrationKey, enabled);
  }

  /// `true` : joystick à gauche, boutons à droite (droitier).
  bool getJoystickLeft() => _prefs.getBool(_joystickLeftKey) ?? true;

  Future<void> setJoystickLeft(bool left) async {
    await _prefs.setBool(_joystickLeftKey, left);
  }

  bool getShowFps() => _prefs.getBool(_showFpsKey) ?? false;

  Future<void> setShowFps(bool show) async {
    await _prefs.setBool(_showFpsKey, show);
  }

  bool getTutorialSeen() => _prefs.getBool(_tutorialSeenKey) ?? false;

  Future<void> setTutorialSeen(bool seen) async {
    await _prefs.setBool(_tutorialSeenKey, seen);
  }

  String? getSelectedShark() => _prefs.getString(_selectedSharkKey);

  Future<void> setSelectedShark(String name) async {
    await _prefs.setString(_selectedSharkKey, name);
  }

  /// Remet uniquement le meilleur score à zéro.
  Future<void> resetHighScore() async {
    await _prefs.remove(_highScoreKey);
  }

  // Reset all data
  Future<void> clearAll() async {
    await _prefs.clear();
  }
}
