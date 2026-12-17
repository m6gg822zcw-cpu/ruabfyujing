import 'package:dsh_app/launch/whale_motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('system icon gives way to one stable moon and a readable wordmark', () {
    expect(WhaleMotion.plate(0), 1);
    expect(WhaleMotion.plate(.12), 0);
    for (final motion in [WhaleMotion.rise, WhaleMotion.orbit, WhaleMotion.word]) {
      expect(motion(0), 0);
      expect(motion(1), 1);
      var last = 0.0;
      for (var frame = 1; frame <= 430; frame++) {
        final value = motion(frame / 430);
        expect(value, inInclusiveRange(last, 1.0));
        last = value;
      }
    }
    expect(WhaleMotion.twinkle(.815), greaterThan(.95));
    expect(WhaleMotion.twinkle(1), closeTo(0, 1e-8));
  });
}
