import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'dashboard_types.dart';

class DashboardHealthPieChartPainter extends CustomPainter {
  const DashboardHealthPieChartPainter({
    required this.slices,
    this.strokeWidth = 18.0,
  });

  final List<DashboardHealthSlice> slices;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = const Color(0xFFE9F1F8);
    canvas.drawCircle(center, radius, trackPaint);

    final activeSlices = slices.where((s) => s.count > 0).toList(growable: false);
    final total = activeSlices.fold<int>(0, (sum, slice) => sum + slice.count);
    if (total == 0) {
      return;
    }

    if (activeSlices.length == 1) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = activeSlices.first.color;
      canvas.drawCircle(center, radius, paint);
      return;
    }

    // Reserve space for rounded stroke caps so adjacent arcs stay separated.
    final capAngle = strokeWidth / radius;
    final gapAngle = capAngle + 0.08;
    var startAngle = -math.pi / 2 + gapAngle / 2;

    for (final slice in activeSlices) {
      final rawSweep = (slice.count / total) * math.pi * 2;
      final sweep = math.max(0.02, rawSweep - gapAngle);

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = slice.color;

      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant DashboardHealthPieChartPainter oldDelegate) {
    return oldDelegate.slices != slices || oldDelegate.strokeWidth != strokeWidth;
  }
}
