import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ekrana bir kez düşen konfeti. Yeniden oynatmak için yeni bir `key` verilir.
class Confetti extends StatelessWidget {
  const Confetti({super.key});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 2200),
          builder: (_, t, __) => CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(t),
          ),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter(this.t);

  final double t;

  static const List<Color> _colors = [
    Color(0xFFD6247F),
    Color(0xFF2F6BFF),
    Color(0xFFFFFFFF),
    Color(0xFF8B3DF0),
    Color(0xFFFFC21A),
    Color(0xFF12803C),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final paint = Paint();
    // Sabit tohum: parçalar her karede aynı yolda ilerler
    final random = math.Random(7);
    for (var i = 0; i < 70; i++) {
      final x = random.nextDouble() * size.width;
      final delay = random.nextDouble() * 0.35;
      final speed = 0.9 + random.nextDouble() * 0.5;
      final spin = (random.nextDouble() - 0.5) * 16;
      final sway = random.nextDouble() * 2 * math.pi;
      final width = 8 + random.nextDouble() * 6;
      final p = (t - delay) / (1 - delay) * speed;
      if (p <= 0) continue;
      canvas.save();
      canvas.translate(
        x + math.sin(sway + p * 7) * 18,
        -20 + p * p * 0.35 * size.height + p * 0.8 * size.height,
      );
      canvas.rotate(sway + spin * p);
      paint.color = _colors[i % _colors.length];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: width, height: 13),
          Radius.circular(i % 4 == 0 ? 7 : 3),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
