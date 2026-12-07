import 'dart:ui';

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

/// A neutral card, with optional bounded backdrop blur over artwork.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.radius = 26,
    this.padding = EdgeInsets.zero,
    this.translucent = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// For static surfaces over artwork, where the backdrop should show through.
  final bool translucent;

  static final _frost = ImageFilter.blur(sigmaX: 6, sigmaY: 6);

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final content = Material(
      type: MaterialType.transparency,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(
          color: translucent ? const Color(0x55FFFFFF) : Colors.white,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
    if (translucent) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: AppCardStyle.shadows,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: BackdropFilter(
            filter: _frost,
            child: DecoratedBox(
              decoration:
                  AppCardStyle.decoration(
                    radius: radius,
                    elevated: false,
                  ).copyWith(
                    border: Border.all(color: const Color(0x55FFFFFF)),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x1FFFFFFF), Color(0x0AFFFFFF)],
                    ),
                  ),
              child: content,
            ),
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: AppCardStyle.decoration(radius: radius),
      child: content,
    );
  }
}
