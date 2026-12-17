import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../launch/custom_launch.dart';
import '../../launch/whale_motion.dart';
import '../../state/app_info.dart';
import '../shell/dream_glyph.dart';
import '../theme/theme.dart';

enum WhaleColours {
  dark(Color(0xFFC4B0FF), DreamGlyph.goldLight),
  light(Color(0xFF7156AC), DreamGlyph.gold);

  const WhaleColours(this.iris, this.gold);
  final Color iris;
  final Color gold;
}

/// Shared by startup and the live preview. Text is laid out once.
class WhaleScene {
  WhaleScene({required this.dark, this.icon, TextStyle? text})
    : colours = dark ? WhaleColours.dark : WhaleColours.light,
      word = TextPainter(
        text: TextSpan(
          text: AppInfo.name,
          style: (text ?? const TextStyle()).merge(
            AppType.wordmark(size: 24, color: dark ? LaunchColors.paper : LaunchColors.ink).copyWith(letterSpacing: 5),
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();

  final bool dark;
  final ui.Image? icon;
  final WhaleColours colours;
  final TextPainter word;

  void dispose() => word.dispose();
}

/// The system icon dissolves into a rising moon. Its guide star sweeps round
/// the crescent, lands at the tip and lights the wordmark. No bitmap blurs.
class WhalePainter extends CustomPainter {
  WhalePainter({required this.scene, required this.cover, required this.progress}) : super(repaint: progress);

  final WhaleScene scene;
  final Rect cover;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final plate = WhaleMotion.plate(t);
    final image = scene.icon;
    if (image != null && plate > 0) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        cover,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: plate),
      );
    }
    if (plate == 1) return;
    final rise = WhaleMotion.rise(t);
    final sweep = WhaleMotion.orbit(t);
    final light = WhaleMotion.twinkle(t);
    final scale = math.min(cover.width / 160, size.shortestSide / 265);
    final c = scene.colours;
    final centre = cover.center.translate(0, (14 - 39 * rise) * scale);
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(scale);
    final glow = c.iris.withValues(alpha: (1 - plate) * (.15 + light * .08));
    canvas.drawCircle(
      Offset.zero,
      132,
      Paint()..shader = ui.Gradient.radial(Offset.zero, 132, [glow, glow.withValues(alpha: 0)]),
    );

    final orbit = Rect.fromCenter(center: Offset.zero, width: 190, height: 100);
    canvas
      ..save()
      ..rotate(-.36)
      ..drawArc(
        orbit,
        -math.pi * .73,
        2 * math.pi * sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = c.iris.withValues(alpha: .18),
      );
    for (final (angle, radius) in const [(.32, 2.4), (2.80, 1.8), (3.63, 2.5), (5.43, 1.8)]) {
      canvas.drawCircle(Offset(95 * math.cos(angle), 50 * math.sin(angle)), radius * sweep, Paint()..color = c.gold);
    }
    canvas.restore();

    final turn = (1 - sweep) * math.pi;
    final star = Offset(14 * sweep - 46 * math.sin(turn), -11 * sweep + 40 * (1 - sweep) - 30 * math.sin(turn));
    canvas
      ..save()
      ..scale((1 - plate) * (1.2 + .24 * rise))
      ..rotate(.35 * (rise - 1))
      ..translate(-54, -54)
      ..drawPath(DreamGlyph.moon, Paint()..shader = scene.dark ? DreamGlyph.dark : DreamGlyph.light)
      ..restore()
      ..save()
      ..translate(1.44 * star.dx, 1.44 * star.dy)
      ..rotate(-turn)
      ..scale((1 - plate) * (.5 + .94 * sweep + .30 * light))
      ..translate(-DreamGlyph.starCentre.dx, -DreamGlyph.starCentre.dy)
      ..drawPath(DreamGlyph.star, Paint()..color = c.gold)
      ..restore();

    final word = scene.word;
    final reveal = WhaleMotion.word(t);
    if (reveal > 0) {
      final pos = Offset((5 - word.width) / 2, 76 + 10 * (1 - reveal));
      if (reveal < 1) canvas.saveLayer(pos & word.size, Paint()..color = Colors.white.withValues(alpha: reveal));
      word.paint(canvas, pos);
      if (reveal < 1) canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(WhalePainter old) => scene != old.scene || cover != old.cover || progress != old.progress;
}
