import 'package:flutter/material.dart';

/// Arayüzün koyu mürekkep rengi: yazılar ve küp tepsisi.
const Color kInk = Color(0xFF1B1A4B);

/// Baloo 2 değişken kalınlıklı bir font; kalınlık `wght` ekseniyle verilir.
TextStyle candyText(double size, {double weight = 700, Color? color}) {
  return TextStyle(
    fontFamily: 'Baloo2',
    fontSize: size,
    height: 1.15,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: weight >= 800 ? FontWeight.w800 : FontWeight.w700,
    fontVariations: [FontVariation('wght', weight)],
    color: color,
  );
}

/// Yüz, kalın alt kenar ve yazı renginden oluşan takım.
class CandyColors {
  const CandyColors(this.face, this.edge, this.ink);

  final Color face;
  final Color edge;
  final Color ink;

  static const gold = CandyColors(Color(0xFFFFC21A), Color(0xFFC47F00), kInk);
  static const blue =
      CandyColors(Color(0xFF2F6BFF), Color(0xFF143FAE), Colors.white);
  static const violet =
      CandyColors(Color(0xFF8B3DF0), Color(0xFF5817AD), Colors.white);
  static const pink =
      CandyColors(Color(0xFFD6247F), Color(0xFF8F0F50), Colors.white);
  static const sky = CandyColors(Color(0xFFBFE9FF), Color(0xFF5FA9D6), kInk);
  static const green =
      CandyColors(Color(0xFF12803C), Color(0xFF0A5426), Colors.white);
  static const orange = CandyColors(Color(0xFFFF8A1F), Color(0xFFB85500), kInk);
  static const red =
      CandyColors(Color(0xFFD92D3A), Color(0xFF8F1620), Colors.white);
  static const spent =
      CandyColors(Color(0xFF66658F), Color(0xFF45446B), Colors.white);
  static const white = CandyColors(Colors.white, Color(0x331B1A4B), kInk);
}

/// Şeker görünümlü yüzey; [onTap] verilirse basınca çöker.
class Candy extends StatefulWidget {
  const Candy({
    super.key,
    required this.colors,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.radius = 18,
    this.depth = 5,
    this.semanticLabel,
    this.wrapSurface,
  });

  final CandyColors colors;
  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final double radius;
  final double depth;

  /// Verilirse içerik yerine ekran okuyucuya bu metin okunur.
  final String? semanticLabel;

  /// Yüzeyi dokunma alanının içinde sarar (ör. dönüş animasyonu); dokunuşlar
  /// animasyon sürerken de kaybolmaz.
  final Widget Function(Widget surface)? wrapSurface;

  @override
  State<Candy> createState() => _CandyState();
}

class _CandyState extends State<Candy> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final radius = BorderRadius.circular(widget.radius);
    final sink = _pressed ? widget.depth * 0.7 : 0.0;
    final surface = AnimatedPadding(
      duration: const Duration(milliseconds: 70),
      padding: EdgeInsets.only(top: sink),
      child: DecoratedBox(
        decoration: BoxDecoration(color: colors.edge, borderRadius: radius),
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 70),
          padding: EdgeInsets.only(bottom: widget.depth - sink),
          // Üst kenardaki ince ışık çizgisi
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(colors.face, Colors.white, 0.4),
              borderRadius: radius,
            ),
            child: Container(
              margin: const EdgeInsets.only(top: 2.5),
              alignment: Alignment.center,
              decoration:
                  BoxDecoration(color: colors.face, borderRadius: radius),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: colors.ink),
                child: IconTheme.merge(
                  data: IconThemeData(color: colors.ink),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final onTap = widget.enabled ? widget.onTap : null;
    final label = widget.semanticLabel;
    return Semantics(
      button: widget.onTap != null,
      enabled: widget.onTap == null ? null : widget.enabled,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        excluding: label != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onTap,
          onTapDown: onTap == null ? null : (_) => _setPressed(true),
          onTapUp: onTap == null ? null : (_) => _setPressed(false),
          onTapCancel: onTap == null ? null : () => _setPressed(false),
          child: Opacity(
            opacity: widget.enabled ? 1 : 0.6,
            child: widget.wrapSurface?.call(surface) ?? surface,
          ),
        ),
      ),
    );
  }
}

/// "Hareketi azalt" açıksa süreyi sıfırlar: animasyon doğrudan son hâline geçer.
Duration motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: milliseconds);
