import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../widgets/game_button.dart';
import '../widgets/ocean_background.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final StorageService _storage = StorageService();
  final AudioService _audio = AudioService();
  double _bgmVolume = 0.5;
  double _sfxVolume = 0.7;
  bool _isMuted = false;
  bool _vibration = true;
  bool _joystickLeft = true;
  bool _showFps = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    await _storage.initialize();
    if (!mounted) return;
    setState(() {
      _vibration = _storage.getVibration();
      _joystickLeft = _storage.getJoystickLeft();
      _showFps = _storage.getShowFps();
      _bgmVolume = _storage.getBGMVolume();
      _sfxVolume = _storage.getSFXVolume();
      _isMuted = _storage.getIsMuted();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OPTIONS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: OceanBackground(
        showFish: false,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // Audio Section
                  _buildSectionTitle('AUDIO'),
                  const SizedBox(height: 16),
                  _buildVolumeSlider(
                    label: 'Musique',
                    value: _bgmVolume,
                    onChanged: _onBGMVolumeChanged,
                    icon: Icons.music_note,
                  ),
                  const SizedBox(height: 16),
                  _buildVolumeSlider(
                    label: 'Effets sonores',
                    value: _sfxVolume,
                    onChanged: _onSFXVolumeChanged,
                    onChangeEnd: (_) => _audio.play(GameSound.eat),
                    icon: Icons.volume_up,
                  ),
                  const SizedBox(height: 16),
                  _buildMuteToggle(),
                  const SizedBox(height: 32),

                  // Gameplay Section
                  _buildSectionTitle('GAMEPLAY'),
                  const SizedBox(height: 16),
                  _buildSettingTile(
                    title: 'Vibration',
                    subtitle: 'Retour haptique lors des événements',
                    trailing: Switch(
                      value: _vibration,
                      onChanged: (v) {
                        setState(() => _vibration = v);
                        _storage.setVibration(v);
                      },
                      activeThumbColor: OceanTheme.lagoonBlue,
                    ),
                  ),
                  _buildSettingTile(
                    title: 'Joystick à gauche',
                    subtitle: _joystickLeft
                        ? 'Joystick à gauche, boutons à droite (droitier)'
                        : 'Joystick à droite, boutons à gauche (gaucher)',
                    trailing: Switch(
                      value: _joystickLeft,
                      onChanged: (v) {
                        setState(() => _joystickLeft = v);
                        _storage.setJoystickLeft(v);
                      },
                      activeThumbColor: OceanTheme.lagoonBlue,
                    ),
                  ),
                  _buildSettingTile(
                    title: 'Afficher FPS',
                    subtitle: 'Compteur de performance',
                    trailing: Switch(
                      value: _showFps,
                      onChanged: (v) {
                        setState(() => _showFps = v);
                        _storage.setShowFps(v);
                      },
                      activeThumbColor: OceanTheme.lagoonBlue,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Data Section
                  _buildSectionTitle('DONNÉES'),
                  const SizedBox(height: 16),
                  GameButton(
                    label: 'RÉINITIALISER LE SCORE',
                    icon: Icons.delete_forever,
                    variant: GameButtonVariant.danger,
                    isFullWidth: true,
                    onPressed: _confirmResetScore,
                  ),
                  const SizedBox(height: 16),
                  GameButton(
                    label: 'EFFACER TOUTES LES DONNÉES',
                    icon: Icons.warning,
                    variant: GameButtonVariant.ghost,
                    isFullWidth: true,
                    onPressed: _confirmClearAll,
                  ),
                  const SizedBox(height: 32),

                  // About
                  _buildSectionTitle('À PROPOS'),
                  const SizedBox(height: 16),
                  _buildInfoTile('Version', '1.0.0'),
                  _buildInfoTile('Moteur', 'Flutter (rendu CustomPainter)'),
                  _buildInfoTile('Licence', 'MIT'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: OceanTheme.lagoonBlue,
        letterSpacing: 1,
      ),
    );
  }

  Widget _buildVolumeSlider({
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
    ValueChanged<double>? onChangeEnd,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OceanTheme.midBlue.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: OceanTheme.lagoonBlue.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: OceanTheme.lagoonBlue, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: OceanTheme.foamWhite,
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: OceanTheme.lagoonBlue,
                    inactiveTrackColor: OceanTheme.lagoonBlue.withValues(
                      alpha: 0.2,
                    ),
                    thumbColor: OceanTheme.lagoonBlue,
                    overlayColor: OceanTheme.lagoonBlue.withValues(alpha: 0.2),
                    valueIndicatorColor: OceanTheme.lagoonBlue,
                    valueIndicatorTextStyle: const TextStyle(
                      color: OceanTheme.foamWhite,
                    ),
                  ),
                  child: Slider(
                    value: value,
                    onChanged: _isMuted ? null : onChanged,
                    onChangeEnd: onChangeEnd,
                    min: 0,
                    max: 1,
                    divisions: 20,
                    label: '${(value * 100).round()}%',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMuteToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OceanTheme.midBlue.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: OceanTheme.lagoonBlue.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            _isMuted ? Icons.volume_off : Icons.volume_up,
            color: OceanTheme.lagoonBlue,
            size: 24,
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Text(
              'Couper tout le son',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: OceanTheme.foamWhite,
              ),
            ),
          ),
          Switch(
            value: _isMuted,
            onChanged: _onMuteChanged,
            activeThumbColor: OceanTheme.lagoonBlue,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OceanTheme.midBlue.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: OceanTheme.lagoonBlue.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: OceanTheme.foamWhite,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: OceanTheme.foamWhite.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: OceanTheme.deepBlue.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OceanTheme.lagoonBlue.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: OceanTheme.foamWhite.withValues(alpha: 0.7),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: OceanTheme.foamWhite,
            ),
          ),
        ],
      ),
    );
  }

  void _onBGMVolumeChanged(double value) {
    setState(() => _bgmVolume = value);
    _audio.setBgmVolume(value);
  }

  void _onSFXVolumeChanged(double value) {
    setState(() => _sfxVolume = value);
    _audio.setSfxVolume(value);
  }

  void _onMuteChanged(bool value) {
    setState(() => _isMuted = value);
    _audio.setMuted(value);
  }

  void _confirmResetScore() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OceanTheme.midBlue,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Réinitialiser le score?',
          style: TextStyle(color: OceanTheme.foamWhite),
        ),
        content: const Text(
          'Cette action est irréversible.',
          style: TextStyle(color: OceanTheme.foamWhite),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(color: OceanTheme.foamWhite),
            ),
          ),
          TextButton(
            onPressed: () async {
              await _storage.resetHighScore();
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Score réinitialisé')),
                );
              }
            },
            child: const Text(
              'Confirmer',
              style: TextStyle(color: OceanTheme.coralRed),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmClearAll() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OceanTheme.midBlue,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Effacer toutes les données?',
          style: TextStyle(color: OceanTheme.foamWhite),
        ),
        content: const Text(
          'Cette action est irréversible.',
          style: TextStyle(color: OceanTheme.foamWhite),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(color: OceanTheme.foamWhite),
            ),
          ),
          TextButton(
            onPressed: () async {
              await _storage.clearAll();
              await _audio.reloadSettings();
              await _loadSettings();
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Données effacées')),
                );
              }
            },
            child: const Text(
              'Confirmer',
              style: TextStyle(color: OceanTheme.coralRed),
            ),
          ),
        ],
      ),
    );
  }
}
