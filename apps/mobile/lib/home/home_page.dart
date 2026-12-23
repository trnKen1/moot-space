import 'package:material_ui/material_ui.dart';

/// The home screen: Ken's painted earth in front of his painted space.
///
/// Both are flat pictures for now. They stay separate layers so that something
/// can be added between them, and so the earth can become a globe on its own.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const spaceKey = Key('home-space');
  static const earthKey = Key('home-earth');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Shows only for the moment before the space picture has loaded.
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/home/space.webp',
            key: spaceKey,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
          Center(
            // A square as wide as the screen's short side. The earth is painted
            // in the middle of a wide transparent canvas, so covering the
            // square trims only empty canvas, never the earth itself.
            child: SizedBox.square(
              dimension: MediaQuery.sizeOf(context).shortestSide,
              child: Image.asset(
                'assets/home/earth.png',
                key: earthKey,
                fit: BoxFit.cover,
                semanticLabel: 'Earth',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
