/// Where the sun is for someone looking at the earth, and how strongly it glows.
class SunView {
  const SunView({required this.x, required this.glow});

  /// How far the sun sits to the side of the earth's centre, measured in earth
  /// radii: 0 is straight behind the earth, positive is to the right.
  final double x;

  /// How strong the glow is, from 0 (gone) to 1 (full eclipse).
  final double glow;
}

/// The furthest the sun may slide sideways, in earth radii. Any further and the
/// black disk in the eclipse photo would show past the earth's edge.
const maxSunDrift = 0.15;

/// Works out the sun's position and glow from how far you've moved around.
///
/// [angle] is in radians. At 0 the sun is straight behind the earth (the
/// eclipse). As it grows you move to the right, so the sun slides out to the
/// right. At pi the sun is behind you.
SunView sunViewFor(double angle) {
  // TODO(Ken): write this. The rules it has to follow are the tests in
  // test/sun_view_test.dart. Until then there is no sun.
  return const SunView(x: 0, glow: 0);
}
