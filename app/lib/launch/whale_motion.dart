import 'dart:math' as math;

import 'package:flutter/animation.dart';

/// Keep the original launch controller's timing and haptic cues. Only the
/// default illustration uses this timeline. Custom media is controlled separately.
abstract final class WhaleMotion {
  static const total = Duration(milliseconds: 4300);

  static double phase(double t, double a, double b) =>
      Curves.easeInOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  static double plate(double t) => 1 - phase(t, 0, .12);
  static double rise(double t) => phase(t, .08, .46);
  static double orbit(double t) => phase(t, .16, .52);
  static double word(double t) => phase(t, .47, .70);
  static double twinkle(double t) => math.pow(math.sin(math.pi * phase(t, .69, .94)), 2).toDouble();
}
