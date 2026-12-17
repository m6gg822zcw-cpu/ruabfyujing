import 'dart:ui';

/// 梦境's crescent and guiding star. The icon uses the middle 72 units of
/// the 108-unit canvas. Both paths have the same winding for monochrome use.
abstract final class DreamGlyph {
  static const box = Rect.fromLTRB(27, 27.796, 81, 81);
  static const aspect = 54 / 53.204;
  static const centroid = Offset(49.38, 57.685);
  static const tileBox = Rect.fromLTWH(18, 18, 72, 72);
  static final tile = RRect.fromRectAndRadius(tileBox, Radius.circular(16));
  static const starCentre = Offset(68, 43);
  static final moon = Path()
    ..moveTo(58, 28)
    ..cubicTo(40, 26, 27, 39, 27, 54)
    ..cubicTo(27, 69, 39, 81, 54, 81)
    ..cubicTo(68, 81, 78, 72, 81, 60)
    ..cubicTo(70, 69, 54, 66, 48, 55)
    ..cubicTo(42, 44, 48, 33, 58, 28)
    ..close();
  static final star = Path()
    ..moveTo(68, 28)
    ..cubicTo(66.2, 39, 65, 41, 55, 43)
    ..cubicTo(65, 45, 66.2, 47, 68, 58)
    ..cubicTo(69.8, 47, 71, 45, 81, 43)
    ..cubicTo(71, 41, 69.8, 39, 68, 28)
    ..close();

  static final tileFill = Gradient.linear(const Offset(18, 18), const Offset(83, 93), const [
    Color(0xFF30255F),
    Color(0xFF8D77E5),
  ]);
  static final light = Gradient.linear(const Offset(34, 34), const Offset(75, 79), const [
    Color(0xFF7B6FB5),
    Color(0xFF352667),
  ]);
  static final dark = Gradient.linear(const Offset(34, 34), const Offset(75, 79), const [
    Color(0xFFFFFEFA),
    Color(0xFFE1DBFF),
  ]);
  static const gold = Color(0xFFB67127);
  static const goldLight = Color(0xFFFFD88A);

  static void draw(Canvas canvas, {required bool onDark, Color? tint}) {
    final ink = Paint();
    if (tint == null) {
      ink.shader = onDark ? dark : light;
    } else {
      ink.color = tint;
    }
    canvas
      ..drawPath(moon, ink)
      ..drawPath(star, Paint()..color = tint ?? (onDark ? goldLight : gold));
  }
}
