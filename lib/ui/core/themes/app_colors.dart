import 'package:flutter/painting.dart';

/// The highlight colours, defined here and nowhere else.
///
/// Green means "long-serving active employee" and nothing else in the app.
abstract final class AppColors {
  /// Background of a highlighted row. Body text on it stays above 4.5:1.
  static const highlightBackground = Color(0xFFE8F5E9);

  /// 4 px left bar of a highlighted row, badge background, legend swatch.
  static const highlightAccent = Color(0xFF2E7D32);

  /// Badge text and icon on [highlightAccent] (contrast about 5.1:1).
  static const onHighlightAccent = Color(0xFFFFFFFF);
}
