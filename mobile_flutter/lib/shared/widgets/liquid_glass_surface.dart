import 'package:flutter/material.dart';

/// Shared by card widgets and existing containers so padding, size and gestures
/// can stay local while the material stays consistent across screens.
class AppCardStyle {
  const AppCardStyle._();

  static BoxDecoration decoration({
    double radius = 26,
    BorderRadius? borderRadius,
    bool elevated = true,
  }) => BoxDecoration(
    borderRadius: borderRadius ?? BorderRadius.circular(radius),
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFCFCFC), Color(0xFFF8F8F8)],
    ),
    border: Border.all(color: Colors.white),
    boxShadow: elevated ? shadows : null,
  );

  static const shadows = [
    BoxShadow(color: Color(0x0C000000), blurRadius: 12, offset: Offset(0, 4)),
  ];
}

/// A quiet, neutral surface without per-card backdrop capture or edge shaders.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.radius = 26,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: AppCardStyle.decoration(radius: radius),
      child: Material(
        type: MaterialType.transparency,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: const BorderSide(color: Colors.white, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
