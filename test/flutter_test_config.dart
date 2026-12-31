import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uses the app's real fonts, so that the tests see how much room text takes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (String family, List<String> files) in const [
    ('Fell', ['IMFellEnglish-Regular', 'IMFellEnglish-Italic']),
    ('Fell SC', ['IMFellEnglishSC-Regular']),
    ('Fell Double Pica', ['IMFellDoublePica-Regular']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
  await testMain();
}
