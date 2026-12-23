import 'package:material_ui/material_ui.dart';

import 'globe/globe_page.dart';

/// Opens the globe test screen instead of the app:
/// flutter run -d chrome -t lib/main_globe.dart
void main() {
  runApp(const MaterialApp(title: 'MootSpace globe test', home: GlobePage()));
}
