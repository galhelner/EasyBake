import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Opens Pierre's portrait centered on screen with a smooth arc-flight
/// expansion from the tapped avatar's bounds over a blurred backdrop.
Future<void> showPierreLogoLightbox(
  BuildContext context, {
  String imageAsset = 'assets/pierre_portrait.png',
}) {
  final box = context.findRenderObject() as RenderBox?;
  final screenSize = MediaQuery.sizeOf(context);
  final disableAnimations = MediaQuery.disableAnimationsOf(context);

  final originRect = (box != null && box.hasSize)
      ? box.localToGlobal(Offset.zero) & box.size
      : Rect.fromCenter(
          center: Offset(screenSize.width / 2, screenSize.height / 2),
          width: 48.0,
          height: 48.0,
        );

  final targetSize = math.min(screenSize.width * 0.68, 280.0);
  final targetRect = Rect.fromCenter(
    center: Offset(screenSize.width / 2, screenSize.height / 2),
    width: targetSize,
    height: targetSize,
  );

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 360),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return const SizedBox.shrink();
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final rectTween = MaterialRectArcTween(
        begin: originRect,
        end: targetRect,
      );

      return AnimatedBuilder(
        animation: curved,
        builder: (context, _) {
          final t = curved.value.clamp(0.0, 1.0);
          final currentRect = rectTween.lerp(t);
          final sigma = 12.0 * t;

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(dialogContext).maybePop(),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                    child: ColoredBox(
                      color: const Color(0xFF0F3559).withValues(alpha: 0.42 * t),
                    ),
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: currentRect,
                child: GestureDetector(
                  onTap: () => Navigator.of(dialogContext).maybePop(),
                  child: _PierreLightboxPortrait(
                    imageAsset: imageAsset,
                    progress: t,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

class _PierreLightboxPortrait extends StatelessWidget {
  const _PierreLightboxPortrait({
    required this.imageAsset,
    required this.progress,
  });

  final String imageAsset;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final padding = lerpDouble(2.0, 6.0, progress) ?? 6.0;
    final borderWidth = lerpDouble(1.5, 3.0, progress) ?? 3.0;
    final shadowBlur = lerpDouble(8.0, 32.0, progress) ?? 32.0;
    final shadowOffsetY = lerpDouble(3.0, 14.0, progress) ?? 14.0;
    final shadowAlpha = lerpDouble(0.18, 0.36, progress) ?? 0.36;

    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFFF6FAFF), Color(0xFFDDEBFF)],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.92),
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F3559).withValues(alpha: shadowAlpha),
            blurRadius: shadowBlur,
            offset: Offset(0, shadowOffsetY),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          imageAsset,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
