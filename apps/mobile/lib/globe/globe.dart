import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

const globeShaderAsset = 'shaders/globe.frag';

/// As far up or down as you can go: straight above the north or south pole.
const maxTilt = math.pi / 2;

/// Draws the globe, filling a square, as seen from [angle] and [tilt].
class GlobePainter extends CustomPainter {
  GlobePainter({
    required this.shader,
    required this.map,
    required this.angle,
    required this.tilt,
  });

  final ui.FragmentShader shader;

  /// The whole surface as a flat picture, twice as wide as it is tall. The
  /// middle faces the sun, and the left and right edges meet on the dark side.
  final ui.Image map;

  /// How far around the earth you've moved, in radians. 0 is the dark side.
  final double angle;

  /// How far up you've moved, in radians. 0 is level with the equator, and
  /// below it is negative.
  final double tilt;

  @override
  void paint(Canvas canvas, Size size) {
    // The numbers match the order the uniforms are declared in globe.frag.
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, angle)
      ..setFloat(3, tilt)
      // Not medium: that blends in a shrunken copy of the map where its left and
      // right edges meet, which shows up as a dotted line down the dark side.
      ..setImageSampler(0, map, filterQuality: FilterQuality.low);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(GlobePainter old) =>
      old.angle != angle ||
      old.tilt != tilt ||
      old.map != map ||
      old.shader != shader;
}

/// The viewer's new angle after a finger moves [dx] pixels sideways.
///
/// The surface follows the finger, so dragging left moves you to the right.
double angleAfterDrag(
  double angle, {
  required double dx,
  required double radius,
}) => angle - dx / radius;

/// The viewer's new tilt after a finger moves [dy] pixels down.
///
/// Dragging down moves you up. It stops above each pole, because going over the
/// top would leave you upside down.
double tiltAfterDrag(
  double tilt, {
  required double dy,
  required double radius,
}) => (tilt + dy / radius).clamp(-maxTilt, maxTilt);

/// How far right to slide space, from 0 up to one [tileWidth].
///
/// One full turn moves it by exactly one picture, so it always joins up.
double spaceShift(double angle, {required double tileWidth}) =>
    angle / (2 * math.pi) * tileWidth % tileWidth;

/// Where the top of space goes, from 0 up to -[spareHeight].
///
/// The picture doesn't repeat up and down, so it's drawn [spareHeight] taller
/// than the screen and only ever slides within that.
double spaceTop(double tilt, {required double spareHeight}) =>
    -spareHeight * (tilt / maxTilt + 1) / 2;

/// PLACEHOLDER: a plain gray map, until Ken's painted one replaces it.
ui.Image placeholderEarthMap() {
  const width = 1024.0;
  const height = 512.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()..color = Colors.grey.shade800,
    )
    ..drawRect(
      const Rect.fromLTWH(width / 4, 0, width / 2, height),
      Paint()..color = Colors.grey.shade400,
    );

  // A line every 30 degrees, so you can see it move.
  final line = Paint()
    ..color = Colors.grey.shade600
    ..strokeWidth = 2;
  for (var i = 0; i <= 12; i++) {
    final x = width * i / 12;
    canvas.drawLine(Offset(x, 0), Offset(x, height), line);
  }
  for (var i = 1; i < 6; i++) {
    final y = height * i / 6;
    canvas.drawLine(Offset(0, y), Offset(width, y), line);
  }

  // Once on the bright side, and once across the seam on the dark side.
  final label = TextPainter(
    text: TextSpan(
      text: 'PLACEHOLDER',
      style: TextStyle(color: Colors.grey.shade600, fontSize: 30),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  for (final x in [0.0, width / 2, width]) {
    label.paint(canvas, Offset(x - label.width / 2, height / 2 + 24));
  }
  label.dispose();

  final picture = recorder.endRecording();
  final image = picture.toImageSync(width.toInt(), height.toInt());
  picture.dispose();
  return image;
}
