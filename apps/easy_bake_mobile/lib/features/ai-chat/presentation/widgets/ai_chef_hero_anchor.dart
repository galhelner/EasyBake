import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

typedef AiChefOriginSnapshot = ({
  Rect buttonRect,
  Rect avatarRect,
  String logoAssetPath,
});

/// Stores the screen-space bounds of the tapped Pierre button and its avatar
/// so the chat popup can grow from the button while animating the logo into
/// its header.
class AiChefHeroAnchor {
  AiChefHeroAnchor._();

  static AiChefOriginSnapshot? _pendingOrigin;
  static DateTime? _capturedAt;

  static void setOrigin({
    required Rect buttonRect,
    required Rect avatarRect,
    String logoAssetPath = 'assets/pierre_portrait.png',
  }) {
    _pendingOrigin = (
      buttonRect: buttonRect,
      avatarRect: avatarRect,
      logoAssetPath: logoAssetPath,
    );
    _capturedAt = DateTime.now();
  }

  static AiChefOriginSnapshot? consumeOrigin() {
    final origin = _pendingOrigin;
    final capturedAt = _capturedAt;
    _pendingOrigin = null;
    _capturedAt = null;
    if (origin == null || capturedAt == null) {
      return null;
    }
    if (DateTime.now().difference(capturedAt).inMilliseconds > 1000) {
      return null;
    }
    return origin;
  }
}

/// Renders Pierre's circular portrait flying along an arc between [originRect]
/// and [targetRect] while the chat popup opens or closes.
class FlyingPierreAvatar extends StatelessWidget {
  const FlyingPierreAvatar({
    super.key,
    required this.animation,
    required this.originRect,
    required this.targetRect,
    this.logoAssetPath = 'assets/pierre_portrait.png',
  });

  final Animation<double> animation;
  final Rect originRect;
  final Rect targetRect;
  final String logoAssetPath;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final rectTween = MaterialRectArcTween(begin: originRect, end: targetRect);

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: curved,
        builder: (context, child) {
          final t = curved.value.clamp(0.0, 1.0);
          final rect = rectTween.lerp(t);
          final borderWidth = lerpDouble(1.2, 1.5, t) ?? 1.5;
          final borderAlpha = lerpDouble(0.78, 0.85, t) ?? 0.85;
          final shadowBlur = lerpDouble(6.0, 10.0, t) ?? 10.0;
          final shadowOffsetY = lerpDouble(2.0, 4.0, t) ?? 4.0;
          final shadowAlpha = lerpDouble(0.22, 0.28, t) ?? 0.28;

          return Stack(
            children: [
              Positioned.fromRect(
                rect: rect,
                child: Container(
                  padding: const EdgeInsets.all(2.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: [Color(0xFFF6FAFF), Color(0xFFDDEBFF)],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: borderAlpha),
                      width: borderWidth,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(
                          0xFF0F3559,
                        ).withValues(alpha: shadowAlpha),
                        blurRadius: shadowBlur,
                        offset: Offset(0, shadowOffsetY),
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
            ],
          );
        },
        child: ClipOval(
          child: Image.asset(logoAssetPath, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
