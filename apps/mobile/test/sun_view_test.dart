import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:moot_space/globe/sun_view.dart';

double radians(num degrees) => degrees * math.pi / 180;

void main() {
  test('the eclipse: straight behind the earth, at full glow', () {
    final sun = sunViewFor(0);

    expect(sun.x, closeTo(0, 1e-9));
    expect(sun.glow, closeTo(1, 1e-9));
  });

  test('moving right slides the sun right, moving left slides it left', () {
    expect(sunViewFor(radians(20)).x, greaterThan(0));
    expect(sunViewFor(radians(-20)).x, lessThan(0));
  });

  test('both directions mirror each other', () {
    for (var degrees = 0; degrees <= 180; degrees += 10) {
      final right = sunViewFor(radians(degrees));
      final left = sunViewFor(radians(-degrees));

      expect(left.x, closeTo(-right.x, 1e-9), reason: 'x at $degrees°');
      expect(left.glow, closeTo(right.glow, 1e-9), reason: 'glow at $degrees°');
    }
  });

  test('the glow only ever fades on the way out, with no sudden jump', () {
    var previous = sunViewFor(0).glow;
    expect(previous, greaterThan(0));

    for (var degrees = 1; degrees <= 90; degrees++) {
      final glow = sunViewFor(radians(degrees)).glow;

      expect(glow, inInclusiveRange(0, previous + 1e-9), reason: '$degrees°');
      expect(previous - glow, lessThan(0.2), reason: 'jump at $degrees°');
      previous = glow;
    }
  });

  test('no glow once you are a quarter turn away or more', () {
    // Also proves the glow was there to begin with.
    expect(sunViewFor(0).glow, greaterThan(0));

    for (var degrees = 90; degrees <= 270; degrees += 10) {
      expect(
        sunViewFor(radians(degrees)).glow,
        closeTo(0, 1e-9),
        reason: '$degrees°',
      );
    }
  });

  test('while it glows, the sun never slides past the limit', () {
    var glowed = false;
    for (var degrees = -180; degrees <= 180; degrees++) {
      final sun = sunViewFor(radians(degrees));
      if (sun.glow <= 1e-9) continue;

      glowed = true;
      expect(
        sun.x.abs(),
        lessThanOrEqualTo(maxSunDrift + 1e-9),
        reason: '$degrees°',
      );
    }
    expect(glowed, isTrue, reason: 'it should glow somewhere');
  });

  test('going all the way around brings you back to the same view', () {
    for (final degrees in [0, 15, 45, 200]) {
      final once = sunViewFor(radians(degrees));
      final again = sunViewFor(radians(degrees + 360));

      expect(again.x, closeTo(once.x, 1e-9), reason: 'x at $degrees°');
      expect(again.glow, closeTo(once.glow, 1e-9), reason: 'glow at $degrees°');
    }
    expect(sunViewFor(radians(360)).glow, closeTo(1, 1e-9));
  });
}
