import 'package:flutter/material.dart';

abstract final class AppTheme {
  /// Material 3, seeded from indigo so nothing apart from the highlight
  /// (see `AppColors`) is green.
  static ThemeData light() =>
      ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo));
}
