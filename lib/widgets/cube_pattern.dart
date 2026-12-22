import 'package:flutter/material.dart';

/// İzometrik küp desenli zemin. Renk takımı zorluk seviyesine göre seçilir:
/// 0 = turkuaz, 1 = mercan, 2 = lila.
class CubePattern extends StatelessWidget {
  const CubePattern({super.key, this.tier = 0, required this.child});

  final int tier;
  final Widget child;

  // Sırasıyla küpün üst, sol ve sağ yüzü
  static const List<List<Color>> _tones = [
    [Color(0xFF86EBE1), Color(0xFF6FDFD4), Color(0xFF5DD2C7)],
    [Color(0xFFFFC6B0), Color(0xFFFFB59B), Color(0xFFFFA78A)],
    [Color(0xFFD6C5FF), Color(0xFFC6B1FF), Color(0xFFB8A0FB)],
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _CubePainter(_tones[tier])),
        ),
        child,
      ],
    );
  }
}

class _CubePainter extends CustomPainter {
  const _CubePainter(this.tones);

  final List<Color> tones;

  static const double _w = 104;
  static const double _h = 60; // üst yüzün yüksekliği = yan yüzün yüksekliği

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final top = Path();
    final right = Path();
    var shifted = false;
    for (var y = -_h * 1.5; y < size.height; y += _h * 1.5) {
      for (var x = shifted ? -_w / 2 : 0.0; x < size.width; x += _w) {
        top.addPolygon([
          Offset(x + _w / 2, y),
          Offset(x + _w, y + _h / 2),
          Offset(x + _w / 2, y + _h),
          Offset(x, y + _h / 2),
        ], true);
        right.addPolygon([
          Offset(x + _w, y + _h / 2),
          Offset(x + _w, y + _h * 1.5),
          Offset(x + _w / 2, y + _h * 2),
          Offset(x + _w / 2, y + _h),
        ], true);
      }
      shifted = !shifted;
    }
    // Sol yüzler zemin renginden gelir
    canvas.drawColor(tones[1], BlendMode.src);
    canvas.drawPath(right, Paint()..color = tones[2]);
    canvas.drawPath(top, Paint()..color = tones[0]);
  }

  @override
  bool shouldRepaint(_CubePainter old) => old.tones != tones;
}
