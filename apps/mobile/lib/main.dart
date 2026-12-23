import 'package:material_ui/material_ui.dart';

import 'home/home_page.dart';

void main() {
  runApp(const MootSpaceApp());
}

class MootSpaceApp extends StatelessWidget {
  const MootSpaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'MootSpace', home: HomePage());
  }
}
