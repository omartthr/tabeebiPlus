import 'dart:math' as math;

import 'package:flutter/widgets.dart';

class MainNavigationLayout extends InheritedWidget {
  const MainNavigationLayout({
    super.key,
    required this.bottomSpace,
    required super.child,
  });

  final double bottomSpace;

  static double reservedBottom(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<MainNavigationLayout>()
          ?.bottomSpace ??
      bottomObstruction(context);

  @override
  bool updateShouldNotify(MainNavigationLayout oldWidget) =>
      oldWidget.bottomSpace != bottomSpace;

  static const barHeight = 72.0;
  static const bottomMargin = 12.0;

  static bool keyboardVisible(BuildContext context) =>
      MediaQuery.viewInsetsOf(context).bottom > 0;

  /// Space occupied by the floating bar, measured from the viewport bottom.
  static double bottomObstruction(BuildContext context) =>
      keyboardVisible(context)
      ? 0
      : barHeight +
            math.max(bottomMargin, MediaQuery.viewPaddingOf(context).bottom);
}
