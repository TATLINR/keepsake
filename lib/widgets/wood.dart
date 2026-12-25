import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Yatay damarlı ahşap yüzey.
class WoodPanel extends StatelessWidget {
  const WoodPanel({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(painter: _GrainPainter(color), child: child),
      );
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(color, BlendMode.src);
    // Tohum sabit: damarlar her çizimde aynı yerde kalır.
    final random = math.Random(size.height.round());
    for (var y = 0.0; y < size.height; y += 2.5 + random.nextDouble() * 5) {
      final dark = random.nextDouble() < 0.65;
      final phase = random.nextDouble() * math.pi * 2;
      final sway = 1 + random.nextDouble() * 2.5;
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 24) {
        path.lineTo(x, y + math.sin(x / 95 + phase) * sway);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6 + random.nextDouble() * 1.4
          ..color = (dark ? Colors.black : const Color(0xFFFFD9A8))
              .withValues(alpha: 0.04 + random.nextDouble() * 0.09),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrainPainter old) => old.color != color;
}
