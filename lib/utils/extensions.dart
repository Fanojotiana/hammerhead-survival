import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:vector_math/vector_math.dart';

extension Vector2Extensions on Vector2 {
  Vector2 normalizedOrZero() {
    final len = length;
    if (len == 0) return Vector2.zero();
    return clone()..scale(1 / len);
  }

  Vector2 clampLength(double min, double max) {
    final len = length;
    if (len == 0) return Vector2.zero();
    final clamped = len.clamp(min, max);
    return clone()..scale(clamped / len);
  }

  Vector2 rotated(double angle) {
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    return Vector2(x * cos - y * sin, x * sin + y * cos);
  }

  /// Cap (atan2) vers [other]. Nommé ainsi pour ne pas être masqué par
  /// `Vector2.angleTo` de vector_math, qui calcule l'angle entre deux vecteurs.
  double headingTo(Vector2 other) {
    return math.atan2(other.y - y, other.x - x);
  }

  Vector2 lerp(Vector2 other, double t) =>
      Vector2(x + (other.x - x) * t, y + (other.y - y) * t);
}

extension DoubleExtensions on double {
  double get clamp01 => clamp(0.0, 1.0).toDouble();

  double roundTo(int decimals) {
    final factor = math.pow(10.0, decimals);
    return (this * factor).round() / factor;
  }

  String toMmSs() {
    final minutes = (this ~/ 60).toString().padLeft(2, '0');
    final seconds = (this % 60).floor().toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

extension ColorExtensions on ui.Color {
  ui.Color withOpacityClamped(double alpha) =>
      withValues(alpha: alpha.clamp(0.0, 1.0));

  ui.Color lighter(double factor) => ui.Color.fromRGBO(
    (r * 255 + (255 - r * 255) * factor).round(),
    (g * 255 + (255 - g * 255) * factor).round(),
    (b * 255 + (255 - b * 255) * factor).round(),
    a,
  );

  ui.Color darker(double factor) => ui.Color.fromRGBO(
    (r * 255 * (1 - factor)).round(),
    (g * 255 * (1 - factor)).round(),
    (b * 255 * (1 - factor)).round(),
    a,
  );
}
