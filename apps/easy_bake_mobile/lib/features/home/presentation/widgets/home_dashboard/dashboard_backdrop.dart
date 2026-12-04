import 'package:material_ui/material_ui.dart';

class DashboardBackdrop extends StatelessWidget {
  const DashboardBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const SizedBox.expand(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [
                  Color(0xFFF6FAFF),
                  Color(0xFFEAF2FB),
                  Color(0xFFF5F7FA),
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),
        ),
        Positioned.directional(
          textDirection: Directionality.of(context),
          top: -72,
          end: -64,
          child: const _AmbientGlow(
            size: 240,
            color: Color(0xFFDDEBFF),
            opacity: 0.7,
          ),
        ),
        Positioned.directional(
          textDirection: Directionality.of(context),
          top: 260,
          start: -96,
          child: const _AmbientGlow(
            size: 220,
            color: Color(0xFF8BB3D6),
            opacity: 0.16,
          ),
        ),
      ],
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}
