import 'package:flutter/material.dart';

/// Transmissive glass over the profile's already-soft ambient background.
/// No additional backdrop pass is needed for this static, diffuse scene.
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
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1840686D),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x0E244947),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(
          foregroundPainter: _GlassRimPainter(radius),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xBAFFFFFF),
                  Color(0x38FFFFFF),
                  Color(0x1891B2B6),
                  Color(0x60FFFFFF),
                ],
                stops: [0, 0.28, 0.72, 1],
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter(this.radius);
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final rim = RRect.fromRectAndRadius(
      bounds.deflate(1),
      Radius.circular(radius - 1),
    );
    // Two close contours give the rounded edge a thick, polished lens profile.
    canvas.drawRRect(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0x8CFFFFFF),
            Color(0x38577E83),
            Color(0xEFFFFFFF),
          ],
          stops: [0, 0.38, 0.72, 1],
        ).createShader(bounds),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        bounds.deflate(3.4),
        Radius.circular(radius - 3.4),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xBFFFFFFF), Color(0x10FFFFFF), Color(0x8AFFFFFF)],
          stops: [0, 0.5, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

/// Soft color behind the profile cards makes their transparency visible.
class ProfileGlassBackdrop extends StatelessWidget {
  const ProfileGlassBackdrop({super.key});

  @override
  Widget build(BuildContext context) => const RepaintBoundary(
    child: CustomPaint(painter: _ProfileBackdropPainter(), size: Size.infinite),
  );
}

class _ProfileBackdropPainter extends CustomPainter {
  const _ProfileBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = const Color(0xFFF1F7F7));
    for (final glow in [
      (const Alignment(-1.1, -0.45), const Color(0x8F84CFC6), 0.95),
      (const Alignment(1.2, 0.05), const Color(0x7084BBDD), 1.1),
      (const Alignment(-0.5, 1.05), const Color(0x6679C7BC), 1.0),
    ]) {
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = RadialGradient(
            center: glow.$1,
            radius: glow.$3,
            colors: [glow.$2, glow.$2.withValues(alpha: 0)],
          ).createShader(bounds),
      );
    }
    final light = Path()
      ..moveTo(size.width * -0.25, size.height * 0.62)
      ..cubicTo(
        size.width * 0.65,
        size.height * 0.62,
        size.width * 0.05,
        size.height * 0.24,
        size.width * 1.3,
        size.height * 0.20,
      );
    canvas.drawPath(
      light,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 32
        ..color = const Color(0x20FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_ProfileBackdropPainter oldDelegate) => false;
}
