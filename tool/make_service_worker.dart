// Writes build/web/sw.js, which lets the web app work offline.
// Run it after `flutter build web`; tool/build_web.sh does both.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Files in the build that the app doesn't need to run.
bool _isUnused(String path) =>
    path.startsWith('.') ||
    path.endsWith('.symbols') ||
    path.endsWith('.map') ||
    path.startsWith('assets/NOTICES') ||
    const {
      'flutter.js', // Already inside flutter_bootstrap.js.
      'flutter_service_worker.js',
      'precache_manifest.json',
      'sw.js',
      'version.json',
    }.contains(path) ||
    // web/flutter_bootstrap.js picks the engine in canvaskit/ itself.
    (path.startsWith('canvaskit/') &&
        path != 'canvaskit/canvaskit.js' &&
        path != 'canvaskit/canvaskit.wasm');

void main() {
  final build = Directory('build/web');
  final template = File('tool/service_worker.js');
  if (!File('${build.path}/index.html').existsSync()) {
    stderr.writeln('No web build found. Run tool/build_web.sh instead.');
    exit(1);
  }

  final paths = [
    for (final file in build.listSync(recursive: true).whereType<File>())
      file.path.substring(build.path.length + 1).replaceAll(r'\', '/'),
  ]..removeWhere(_isUnused);
  paths.sort();

  final files = {
    for (final path in paths)
      path: sha256.convert(File('${build.path}/$path').readAsBytesSync()),
  }.map((path, digest) => MapEntry(path, '$digest'));

  // Changes whenever the app or this worker does.
  final source = template.readAsStringSync();
  final version = '${sha256.convert(utf8.encode(source + jsonEncode(files)))}'
      .substring(0, 12);

  File('${build.path}/sw.js').writeAsStringSync(
    source
        .replaceFirst('__VERSION__', version)
        .replaceFirst(
          '__FILES__',
          const JsonEncoder.withIndent('  ').convert(files),
        ),
  );
  stdout.writeln('Offline copy: version $version, ${files.length} files');
}
