import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:witch_hunt_flutter/game/store.dart';

/// The random name this phone uses at tables, so that it gets its seat back
/// after a refresh. It says nothing about the phone or its owner.
Future<String> readPhoneName(Store store) async {
  try {
    final saved = await store.read(Memory.guest);
    if (saved != null && saved.length == 24) return saved;
  } catch (error) {
    debugPrint('This phone has no name yet: $error');
  }
  final random = Random.secure();
  final name = base64Url.encode([
    for (var i = 0; i < 18; i++) random.nextInt(256),
  ]);
  try {
    await store.write(Memory.guest, name);
  } catch (error) {
    debugPrint('This phone could not keep its name: $error');
  }
  return name;
}
