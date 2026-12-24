import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'globe.dart';
import 'sun_view.dart';

/// A test screen for moving around the earth. Not part of the app yet.
///
/// Run it with: flutter run -d chrome -t lib/main_globe.dart
class GlobePage extends StatefulWidget {
  const GlobePage({super.key});

  @override
  State<GlobePage> createState() => _GlobePageState();
}

class _GlobePageState extends State<GlobePage> {
  /// Starts a quarter turn from the eclipse, lit from the right.
  double _angle = math.pi / 2;

  /// Starts level with the equator.
  double _tilt = 0;

  final ui.Image _map = placeholderEarthMap();
  ui.FragmentShader? _shader;
  Object? _shaderError;

  @override
  void initState() {
    super.initState();
    _loadShader();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(globeShaderAsset);
      if (mounted) setState(() => _shader = program.fragmentShader());
    } catch (error) {
      if (mounted) setState(() => _shaderError = error);
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sun = sunViewFor(_angle);
    final shader = _shader;

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screen = constraints.biggest;
          final centre = screen.center(Offset.zero);
          // The same size as the painted earth on the homepage.
          final radius = screen.shortestSide * 0.42;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (drag) => setState(() {
              _angle = angleAfterDrag(
                _angle,
                dx: drag.delta.dx,
                radius: radius,
              );
              _tilt = tiltAfterDrag(_tilt, dy: drag.delta.dy, radius: radius);
            }),
            // Back to front: space, sun, earth.
            child: Stack(
              fit: StackFit.expand,
              children: [
                ..._space(screen),
                Positioned.fromRect(
                  rect: Rect.fromCircle(
                    center: centre.translate(sun.x * radius, 0),
                    radius: radius * 2,
                  ),
                  child: Opacity(
                    opacity: sun.glow,
                    child: const _PlaceholderGlow(),
                  ),
                ),
                if (shader != null)
                  Positioned.fromRect(
                    rect: Rect.fromCircle(center: centre, radius: radius),
                    child: Semantics(
                      label: 'Earth',
                      image: true,
                      child: CustomPaint(
                        painter: GlobePainter(
                          shader: shader,
                          map: _map,
                          angle: _angle,
                          tilt: _tilt,
                        ),
                      ),
                    ),
                  ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _shaderError == null
                          ? _readout(sun)
                          : 'Could not load the globe: $_shaderError',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Ken's space picture, repeated sideways to fill the screen as it slides,
  /// and half as tall again as the screen so it can slide up and down.
  /// The joins show until there's a version whose left and right edges match.
  List<Widget> _space(Size screen) {
    final tileHeight = screen.height * 1.5;
    final tileWidth = tileHeight * 1848 / 1056;
    final shift = spaceShift(_angle, tileWidth: tileWidth);
    final top = spaceTop(_tilt, spareHeight: tileHeight - screen.height);

    return [
      for (var x = shift - tileWidth; x < screen.width; x += tileWidth)
        Positioned(
          left: x,
          top: top,
          width: tileWidth,
          height: tileHeight,
          child: Image.asset(
            'assets/home/space.webp',
            fit: BoxFit.fill,
            excludeFromSemantics: true,
          ),
        ),
    ];
  }

  String _readout(SunView sun) {
    final degrees = (_angle * 180 / math.pi).round() % 360;
    final up = (_tilt * 180 / math.pi).round();
    return 'Test screen: drag to move around\n'
        'angle $degrees°   up $up°\n'
        'sun x ${sun.x.toStringAsFixed(2)}   glow ${sun.glow.toStringAsFixed(2)}';
  }
}

/// PLACEHOLDER: a plain gray glow where the eclipse photo will go.
class _PlaceholderGlow extends StatelessWidget {
  const _PlaceholderGlow();

  @override
  Widget build(BuildContext context) {
    final colour = Colors.grey.shade300;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [colour, colour, colour.withValues(alpha: 0)],
          stops: const [0, 0.45, 1],
        ),
      ),
    );
  }
}
