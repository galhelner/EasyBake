import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

const _skeletonBaseColor = Color(0xFFE0E0E0);
const _skeletonHighlightColor = Color(0xFFF5F5F5);

/// Shares a single [Shimmer] animation across all descendant [Skeleton] widgets.
///
/// Wrap a loading card or section's placeholder content in [SkeletonScope] so
/// multiple [Skeleton] boxes animate in sync using one animation controller.
/// Keep opaque card backgrounds and borders outside [SkeletonScope] so only
/// the placeholder shapes shimmer.
class SkeletonScope extends StatelessWidget {
  const SkeletonScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: _skeletonBaseColor,
      highlightColor: _skeletonHighlightColor,
      child: _SkeletonScopeMarker(child: child),
    );
  }
}

class _SkeletonScopeMarker extends InheritedWidget {
  const _SkeletonScopeMarker({required super.child});

  static bool isActive(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_SkeletonScopeMarker>() !=
        null;
  }

  @override
  bool updateShouldNotify(_SkeletonScopeMarker oldWidget) => false;
}

/// A reusable skeleton/placeholder widget using Shimmer effect.
///
/// When placed inside a [SkeletonScope], it renders a plain placeholder box
/// driven by the ancestor shimmer. Otherwise, it wraps itself in its own
/// [Shimmer.fromColors].
class Skeleton extends StatelessWidget {
  final double height;
  final double? width;
  final double borderRadius;

  const Skeleton({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );

    if (_SkeletonScopeMarker.isActive(context)) {
      return box;
    }

    return Shimmer.fromColors(
      baseColor: _skeletonBaseColor,
      highlightColor: _skeletonHighlightColor,
      child: box,
    );
  }
}
