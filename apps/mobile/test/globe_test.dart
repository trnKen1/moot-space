import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

import 'package:moot_space/globe/globe.dart';
import 'package:moot_space/globe/globe_page.dart';

const white = Color(0xFFFFFFFF);
const black = Color(0xFF000000);

/// A map that is white on the side facing the sun and black on the other.
ui.Image dayNightMap() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawRect(const Rect.fromLTWH(0, 0, 200, 100), Paint()..color = black)
    ..drawRect(const Rect.fromLTWH(50, 0, 100, 100), Paint()..color = white);
  return recorder.endRecording().toImageSync(200, 100);
}

/// A map that is white above the equator and black below it.
ui.Image northSouthMap() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawRect(const Rect.fromLTWH(0, 0, 200, 100), Paint()..color = black)
    ..drawRect(const Rect.fromLTWH(0, 0, 200, 50), Paint()..color = white);
  return recorder.endRecording().toImageSync(200, 100);
}

/// Draws the globe seen from [angle] and [tilt], and returns a way to read its
/// colours, with x and y running from -1 to 1 across the globe.
Future<Color Function(double x, double y)> drawGlobe(
  double angle, {
  double tilt = 0,
  ui.Image? map,
}) async {
  const size = 100;
  final program = await ui.FragmentProgram.fromAsset(globeShaderAsset);
  final recorder = ui.PictureRecorder();
  GlobePainter(
    shader: program.fragmentShader(),
    map: map ?? dayNightMap(),
    angle: angle,
    tilt: tilt,
  ).paint(Canvas(recorder), const Size.square(100));
  final image = await recorder.endRecording().toImage(size, size);
  final bytes = (await image.toByteData())!;

  return (x, y) {
    final column = ((x + 1) / 2 * size).floor();
    final row = ((y + 1) / 2 * size).floor();
    final i = (row * size + column) * 4;
    return Color.fromARGB(
      bytes.getUint8(i + 3),
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    );
  };
}

void main() {
  group('the globe', () {
    testWidgets('shows its dark side during the eclipse', (tester) async {
      final colorAt = (await tester.runAsync(() => drawGlobe(0)))!;

      expect(colorAt(-0.5, 0.3), black);
      expect(colorAt(0.5, 0.3), black);
    });

    testWidgets('is lit from the right a quarter turn on', (tester) async {
      final colorAt = (await tester.runAsync(() => drawGlobe(math.pi / 2)))!;

      expect(colorAt(-0.5, 0.3), black);
      expect(colorAt(0.5, 0.3), white);
    });

    testWidgets('shows its bright side with the sun behind you', (
      tester,
    ) async {
      final colorAt = (await tester.runAsync(() => drawGlobe(math.pi)))!;

      expect(colorAt(-0.5, 0.3), white);
      expect(colorAt(0.5, 0.3), white);
    });

    testWidgets('is round, with nothing drawn in the corners', (tester) async {
      final colorAt = (await tester.runAsync(() => drawGlobe(math.pi)))!;

      expect(colorAt(-0.9, -0.9).a, 0);
      expect(colorAt(0.9, 0.9).a, 0);
    });

    testWidgets('shows the north at the top when you are level with it', (
      tester,
    ) async {
      final colorAt = (await tester.runAsync(
        () => drawGlobe(0, map: northSouthMap()),
      ))!;

      expect(colorAt(0.3, -0.5), white);
      expect(colorAt(0.3, 0.5), black);
    });

    testWidgets('shows only the north from above, only the south from below', (
      tester,
    ) async {
      final above = (await tester.runAsync(
        () => drawGlobe(0, tilt: maxTilt, map: northSouthMap()),
      ))!;
      final below = (await tester.runAsync(
        () => drawGlobe(0, tilt: -maxTilt, map: northSouthMap()),
      ))!;

      for (final y in [-0.7, 0.0, 0.7]) {
        expect(above(0.3, y), white, reason: 'above, at $y');
        expect(below(0.3, y), black, reason: 'below, at $y');
      }
    });

    testWidgets('stays lit from the right while you move up', (tester) async {
      final colorAt = (await tester.runAsync(
        () => drawGlobe(math.pi / 2, tilt: 0.8),
      ))!;

      expect(colorAt(-0.5, 0.3), black);
      expect(colorAt(0.5, 0.3), white);
    });
  });

  group('moving around it', () {
    test('dragging left moves you right, following your finger', () {
      // Dragging by one radius turns one radian, so the middle of the globe
      // stays under your finger.
      expect(angleAfterDrag(1, dx: -50, radius: 50), closeTo(2, 1e-9));
      expect(angleAfterDrag(1, dx: 50, radius: 50), closeTo(0, 1e-9));
    });

    test('dragging down moves you up, following your finger', () {
      expect(tiltAfterDrag(0.5, dy: 50, radius: 100), closeTo(1, 1e-9));
      expect(tiltAfterDrag(0.5, dy: -50, radius: 100), closeTo(0, 1e-9));
    });

    test('you stop at the top and bottom instead of going over', () {
      expect(tiltAfterDrag(0, dy: 9999, radius: 100), maxTilt);
      expect(tiltAfterDrag(0, dy: -9999, radius: 100), -maxTilt);
    });

    test('space slides the opposite way to the globe', () {
      // Moving right: the globe's surface slides left, far away things right.
      expect(spaceShift(0.1, tileWidth: 1000), greaterThan(0));
      // Moving up: the surface slides down, far away things up.
      expect(
        spaceTop(0.1, spareHeight: 100),
        lessThan(spaceTop(0, spareHeight: 100)),
      );
    });

    test('space always covers the screen from top to bottom', () {
      expect(spaceTop(-maxTilt, spareHeight: 100), closeTo(0, 1e-9));
      expect(spaceTop(maxTilt, spareHeight: 100), closeTo(-100, 1e-9));
    });

    test('space is back where it started after a full turn', () {
      final start = spaceShift(1, tileWidth: 1000);

      expect(
        spaceShift(1 + 2 * math.pi, tileWidth: 1000),
        closeTo(start, 1e-6),
      );
      expect(spaceShift(-1, tileWidth: 1000), inInclusiveRange(0, 1000));
    });

    testWidgets('dragging the screen changes your view', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: GlobePage()));
      expect(find.textContaining('90°'), findsOneWidget);

      await tester.drag(find.byType(GlobePage), const Offset(-120, 0));
      await tester.pump();

      expect(find.textContaining('90°'), findsNothing);
    });

    testWidgets('one diagonal drag moves you both ways at once', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: GlobePage()));
      expect(find.textContaining('angle 90°   up 0°'), findsOneWidget);

      await tester.drag(find.byType(GlobePage), const Offset(-120, 120));
      await tester.pump();

      expect(find.textContaining('angle 90°'), findsNothing);
      expect(find.textContaining('up 0°'), findsNothing);
    });
  });
}
