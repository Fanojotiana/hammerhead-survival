import 'package:flutter/material.dart';

import 'theme.dart';
import '../screens/home_screen.dart';

class HammerheadApp extends StatelessWidget {
  const HammerheadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hammerhead Survival',
      debugShowCheckedModeBanner: false,
      theme: OceanTheme.theme,
      home: const HomeScreen(),
      navigatorObservers: [],
    );
  }
}
