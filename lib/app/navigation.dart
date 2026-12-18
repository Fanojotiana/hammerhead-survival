import 'package:flutter/material.dart';

import '../game/config/shark_species.dart';
import '../screens/game_screen.dart';
import '../screens/home_screen.dart';
import '../screens/shark_select_screen.dart';

class AppNavigation {
  static Route<T> _fade<T>(Widget page) => PageRouteBuilder<T>(
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    transitionDuration: const Duration(milliseconds: 300),
  );

  /// Accueil → choix du requin.
  static void pushGameScreen(BuildContext context) {
    Navigator.of(context).push(_fade<void>(const SharkSelectScreen()));
  }

  /// Choix du requin → partie (remplace l'écran de choix).
  static void replaceWithGameScreen(
    BuildContext context,
    SharkSpecies species,
  ) {
    Navigator.of(context)
        .pushReplacement(_fade<void>(GameScreen(species: species)));
  }

  static void pushHomeScreen(BuildContext context) {
    Navigator.of(context)
        .pushAndRemoveUntil(_fade<void>(const HomeScreen()), (route) => false);
  }
}
