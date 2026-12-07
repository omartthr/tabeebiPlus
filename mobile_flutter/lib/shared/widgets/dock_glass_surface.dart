import 'dart:ui';

import 'package:flutter/material.dart';

/// The navigation dock's refractive material, sized for standalone panels.
class DockGlassSurface extends StatefulWidget {
  const DockGlassSurface({
    super.key,
    required this.child,
    this.radius = 26,
    this.padding = EdgeInsets.zero,
    this.magnify = true,
    this.active = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool magnify;
  final bool active;

  @override
  State<DockGlassSurface> createState() => _DockGlassSurfaceState();
}

class _DockGlassSurfaceState extends State<DockGlassSurface> {
  static Future<FragmentProgram>? _program;
  static final _fallback = ImageFilter.blur(sigmaX: 5, sigmaY: 5);
  FragmentShader? _shader;
  ImageFilter _filter = _fallback;

  @override
  void initState() {
    super.initState();
    if (widget.magnify && ImageFilter.isShaderFilterSupported) _loadShader();
  }

  Future<void> _loadShader() async {
    try {
      final program = await (_program ??= FragmentProgram.fromAsset(
        'shaders/welcome_glass.frag',
      ));
      if (!mounted) return;
      final shader = program.fragmentShader();
      setState(() {
        _shader = shader;
        _filter = ImageFilter.shader(shader);
      });
    } catch (_) {
      // Keep the dock's blur fallback on renderers without shader support.
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(color: Color(0x0DFFFFFF), blurRadius: 8),
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: _filter,
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                color: widget.active
                    ? const Color(0x30FFFFFF)
                    : const Color(0x0CFFFFFF),
                border: Border.all(
                  color: widget.active
                      ? const Color(0x99FFFFFF)
                      : const Color(0x66FFFFFF),
                  width: 0.9,
                ),
              ),
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
