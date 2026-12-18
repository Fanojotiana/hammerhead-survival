import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hammerhead_survival/game/config/game_config.dart';
import 'package:hammerhead_survival/game/hammerhead_world.dart';
import 'package:hammerhead_survival/services/audio_service.dart';

void main() {
  test('Tous les fichiers audio existent et sont déclarés', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/audio/'));
    for (final s in GameSound.values) {
      expect(
        File('assets/audio/${s.file}').existsSync(),
        isTrue,
        reason: s.file,
      );
    }
    expect(File('assets/audio/bgm_ocean.wav').existsSync(), isTrue);
  });

  test('AudioService non initialisé : appels sans effet ni erreur', () async {
    final audio = AudioService();
    expect(audio.isReady, isFalse);
    audio.play(GameSound.bite);
    await audio.playBgm();
    await audio.setDucked(true);
    await audio.stopBgm();
  });

  group('Événements sonores du monde', () {
    late HammerheadWorld world;
    final sounds = <GameSound>[];

    setUp(() {
      sounds.clear();
      world = HammerheadWorld(onSound: sounds.add)
        ..setViewport(const Size(400, 800))
        ..start();
    });
    tearDown(() => world.dispose());

    test('Morsure + manger', () {
      world.fishes
        ..clear()
        ..add(
          Fish(
            type: FishType.goldenFish,
            position: world.mouthPosition,
            heading: 0,
          ),
        );
      world.bite();
      expect(sounds, [GameSound.bite, GameSound.golden]);
    });

    test('Dégâts puis game over', () {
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
            type: PredatorType.giantJellyfish,
            position: world.playerPosition,
            heading: 0,
          ),
        );
      world.update(1 / 60);
      expect(sounds, containsAllInOrder([GameSound.hurt, GameSound.gameOver]));
    });

    test('Sprint et alerte prédateur', () {
      world.setInput(const Offset(1, 0));
      world.setSprint(true);
      world.predators
        ..clear()
        ..add(
          Predator(
            type: PredatorType.greatWhiteShark,
            position: world.playerPosition + const Offset(300, 0),
            heading: 3.14,
          ),
        );
      world.update(1 / 60);
      expect(sounds, containsAll([GameSound.sprint, GameSound.danger]));
    });
  });
}
