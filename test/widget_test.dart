import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hammerhead_survival/app/app.dart';
import 'package:hammerhead_survival/game/config/shark_species.dart';
import 'package:hammerhead_survival/screens/game_over_screen.dart';
import 'package:hammerhead_survival/game/config/game_config.dart';
import 'package:hammerhead_survival/screens/game_screen.dart';
import 'package:hammerhead_survival/screens/shark_select_screen.dart';
import 'package:hammerhead_survival/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Petit téléphone en paysage pour détecter les débordements.
  void useSmallPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('Accueil affiche titre et boutons', (tester) async {
    SharedPreferences.setMockInitialValues({'high_score': 420});
    useSmallPhone(tester);
    await tester.pumpWidget(const HammerheadApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('JOUER'), findsOneWidget);
    expect(find.text('OPTIONS'), findsOneWidget);
    expect(find.text('420'), findsOneWidget);
  });

  testWidgets('Partie : tutoriel, compte à rebours, HUD, pause', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    useSmallPhone(tester);
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    // Premier lancement : tutoriel
    expect(find.text('COMMENT JOUER'), findsOneWidget);
    await tester.ensureVisible(find.text("C'EST PARTI !"));
    await tester.pump();
    await tester.tap(find.text("C'EST PARTI !"));
    await tester.pump();

    // Compte à rebours puis jeu
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('VIE'), findsOneWidget);
    expect(find.text('MORDRE'), findsOneWidget);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('PAUSE'), findsOneWidget);

    await tester.tap(find.text('REPRENDRE'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('PAUSE'), findsNothing);
  });

  testWidgets('Options : interrupteurs persistés', (tester) async {
    SharedPreferences.setMockInitialValues({});
    useSmallPhone(tester);
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.scrollUntilVisible(
      find.text('Afficher FPS'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    final fpsSwitch = find.descendant(
      of: find
          .ancestor(of: find.text('Afficher FPS'), matching: find.byType(Row))
          .first,
      matching: find.byType(Switch),
    );
    await tester.ensureVisible(fpsSwitch);
    await tester.pump();
    await tester.tap(fpsSwitch);
    await tester.pump(const Duration(milliseconds: 100));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('show_fps'), isTrue);
  });

  testWidgets('Choix du requin : sélection persistée', (tester) async {
    SharedPreferences.setMockInitialValues({});
    useSmallPhone(tester);
    await tester.pumpWidget(const MaterialApp(home: SharkSelectScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('REQUIN-MARTEAU'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Requin-scie'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('REQUIN-SCIE'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('selected_shark'), 'sawshark');
  });

  for (final species in SharkSpecies.values) {
    testWidgets('Partie jouable avec ${species.label}', (tester) async {
      SharedPreferences.setMockInitialValues({'tutorial_seen': true});
      useSmallPhone(tester);
      await tester.pumpWidget(MaterialApp(home: GameScreen(species: species)));
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('MORDRE'), findsOneWidget);
    });
  }

  testWidgets('Écran de fin en paysage sans débordement', (tester) async {
    useSmallPhone(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameOverScreen(
            isVictory: false,
            score: 1234,
            highScore: 900,
            cause: GameResultCause.predator,
            survivalTime: 125,
            fishEaten: 12,
            predatorsAvoided: 4,
            speciesName: 'Requin-scie',
            onRetry: () {},
            onMenu: () {},
            onChangeShark: () {},
          ),
        ),
      ),
    );
    expect(find.text('REJOUER'), findsOneWidget);
    expect(find.text('NOUVEAU RECORD !'), findsOneWidget);
  });
}
