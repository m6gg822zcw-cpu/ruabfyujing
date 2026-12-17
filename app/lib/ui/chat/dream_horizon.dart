import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pets/pet_signals.dart' show petTakesWhaleProvider;
import '../shell/brand_mark.dart';
import '../shell/dream_glyph.dart';
import '../theme/theme.dart';

/// A still illustration behind the greeting. Show the crescent instead of a
/// second fox when the actual pet is on the composer. Layout stays constant.
class DreamHorizon extends ConsumerWidget {
  const DreamHorizon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final height = screen.height <= 540
        ? 64.0
        : screen.height < 735
        ? 90.0
        : 116.0;
    final petOnScreen = ref.watch(petTakesWhaleProvider);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: FittedBox(
            fit: BoxFit.contain,
            child: CustomPaint(
              painter: _Moonrise(scheme.primary, scheme.brightness == Brightness.dark),
              child: SizedBox(
                width: 360,
                height: 116,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.quick),
                    child: petOnScreen
                        ? const BrandMark(size: 60)
                        : Image.asset(
                            'assets/pets/yunzhao/portrait.png',
                            width: 108,
                            height: 108,
                            filterQuality: FilterQuality.high,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three ridges recede into the sky. A static vector backdrop scales with
/// compact phones and stays in one repaint boundary while the chat changes.
class _Moonrise extends CustomPainter {
  const _Moonrise(this.iris, this.dark);
  final Color iris;
  final bool dark;
  static const _bounds = Rect.fromLTWH(0, 0, 360, 116);
  static const _centre = Offset(180, 54);

  @override
  void paint(Canvas canvas, Size size) {
    final gold = dark ? DreamGlyph.goldLight : DreamGlyph.gold;
    final clear = iris.withValues(alpha: 0);
    final fill = Paint();
    canvas.drawOval(
      const Rect.fromLTWH(55, 0, 250, 116),
      fill
        ..shader = RadialGradient(
          colors: [
            iris.withValues(alpha: dark ? .22 : .18),
            clear,
          ],
        ).createShader(Rect.fromCenter(center: _centre, width: 170, height: 170)),
    );
    // Arcs behind the crest of the hills.
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = iris.withValues(alpha: .29);
    canvas
      ..drawArc(const Rect.fromLTWH(99, 5, 162, 165), -2.89, 2.65, false, orbit)
      ..drawArc(const Rect.fromLTWH(111, 15, 138, 146), -1.34, 1.15, false, orbit..color = gold.withValues(alpha: .53));
    void ridge(Path path, double opacity) {
      final tint = iris.withValues(alpha: opacity);
      fill.shader = LinearGradient(
        colors: [clear, tint, tint, clear],
        stops: const [0, .24, .76, 1],
      ).createShader(_bounds);
      canvas.drawPath(path, fill);
    }

    ridge(
      Path()
        ..moveTo(0, 74)
        ..lineTo(54, 46)
        ..lineTo(70, 54)
        ..lineTo(96, 31)
        ..lineTo(151, 71)
        ..lineTo(199, 68)
        ..lineTo(255, 39)
        ..lineTo(286, 58)
        ..lineTo(322, 46)
        ..lineTo(360, 76)
        ..close(),
      .10,
    );
    ridge(
      Path()
        ..moveTo(0, 80)
        ..quadraticBezierTo(34, 78, 73, 58)
        ..quadraticBezierTo(146, 83, 185, 72)
        ..quadraticBezierTo(238, 50, 268, 61)
        ..quadraticBezierTo(302, 78, 360, 66)
        ..lineTo(360, 86)
        ..lineTo(0, 86)
        ..close(),
      .14,
    );
    ridge(
      Path()
        ..moveTo(0, 86)
        ..quadraticBezierTo(78, 61, 154, 86)
        ..quadraticBezierTo(230, 99, 291, 68)
        ..quadraticBezierTo(335, 77, 360, 84)
        ..lineTo(360, 89)
        ..lineTo(0, 89)
        ..close(),
      .18,
    );
    fill
      ..shader = null
      ..color = iris.withValues(alpha: .23)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.2;
    for (final (x, y, width) in const [
      (47.0, 93.0, 61.0),
      (104.0, 98.0, 22.0),
      (239.0, 94.0, 43.0),
      (225.0, 99.0, 26.0),
    ]) {
      canvas.drawLine(Offset(x, y), Offset(x + width, y), fill);
    }

    void spark(double x, double y, double r, Color color) {
      canvas
        ..save()
        ..translate(x, y)
        ..scale(r / 15)
        ..translate(-DreamGlyph.starCentre.dx, -DreamGlyph.starCentre.dy)
        ..drawPath(DreamGlyph.star, fill..color = color)
        ..restore();
    }

    spark(62, 26, 5, gold);
    spark(122, 29, 7, gold);
    spark(237, 20, 4, iris);
    spark(289, 34, 8, gold);
    spark(312, 16, 3.5, iris);
    for (final p in const [Offset(83, 14), Offset(254, 29), Offset(280, 12), Offset(325, 41), Offset(35, 38)]) {
      canvas.drawCircle(p, 1.35, fill..color = iris.withValues(alpha: .53));
    }
  }

  @override
  bool shouldRepaint(_Moonrise old) => iris != old.iris || dark != old.dark;
}
