import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void loadTestFont() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await loader.load();
  });
}
