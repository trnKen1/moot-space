import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moot_space/home/home_page.dart';
import 'package:moot_space/main.dart';

/// Opens the app on a screen of [size] logical pixels.
Future<void> openApp(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MootSpaceApp());
}

void main() {
  const screens = {
    'phone portrait': Size(390, 844),
    'phone landscape': Size(844, 390),
    'desktop': Size(1440, 900),
  };

  for (final MapEntry(key: name, value: size) in screens.entries) {
    testWidgets('space fills the screen on $name', (tester) async {
      await openApp(tester, size);

      expect(tester.getRect(find.byKey(HomePage.spaceKey)), Offset.zero & size);
    });

    testWidgets('the whole earth fits, centred, on $name', (tester) async {
      await openApp(tester, size);

      final earth = tester.getRect(find.byKey(HomePage.earthKey));
      expect(earth.size, Size.square(size.shortestSide));
      expect(earth.center, (Offset.zero & size).center);
    });
  }

  testWidgets('screen readers hear the earth but not the background', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester, const Size(390, 844));

    expect(find.bySemanticsLabel('Earth'), findsOneWidget);
    final space = tester.widget<Image>(find.byKey(HomePage.spaceKey));
    expect(space.excludeFromSemantics, isTrue);
    semantics.dispose();
  });
}
