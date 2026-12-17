import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// PRD 虚线卡片（「+ 加入另一件硬件」「+ 加其他零件」）：
/// 虚线描边 + 居中内容。
class DashedBorderCard extends StatelessWidget {
  const DashedBorderCard({
    super.key,
    required this.child,
    required this.borderColor,
    this.height = 56,
    this.onTap,
  });

  final Widget child;
  final Color borderColor;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.md),
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedBorderPainter(color: borderColor),
        child: SizedBox(height: height, width: double.infinity, child: Center(child: child)),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;
  static const _dash = 6.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(Radii.md),
    );
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var start = 0.0;
      while (start < metric.length) {
        final end = (start + _dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(start, end), paint);
        start = end + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}
