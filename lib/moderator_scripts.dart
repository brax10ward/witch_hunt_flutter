import 'dart:async';

import 'package:witch_hunt_flutter/narrator.dart';

/// The time players get to act on a line before the next one starts.
const Duration beat = Duration(seconds: 3);

/// Speaks [line], then waits until it's finished and at least a [beat] has
/// passed since it started.
Future<void> _sayAndWait(Narrator narrator, String line) =>
    Future.wait([narrator.say(line), Future<void>.delayed(beat)]);

const startBlackCat = [
  'All players close your eyes.',
  'Witches, please open your eyes and tap on any player to give the Black Cat. You may tap on yourself.',
];

Future<void> speakStartBlackCat(Narrator narrator) async {
  await _sayAndWait(narrator, startBlackCat[0]);
  unawaited(narrator.say(startBlackCat[1]));
}

const endBlackCat = [
  'Witches, please close your eyes.',
  'Everyone, please open your eyes.',
];

Future<void> speakEndBlackCat(Narrator narrator) async {
  await _sayAndWait(narrator, endBlackCat[0]);
  unawaited(narrator.say(endBlackCat[1]));
}

const startNightPhase = [
  'All players close your eyes.',
  'If you have a Witch card, or ever had a Witch card, please open your eyes and tap any player to Kill. You may select yourself.',
];

Future<void> speakStartNightPhase(Narrator narrator) async {
  await _sayAndWait(narrator, startNightPhase[0]);
  unawaited(narrator.say(startNightPhase[1]));
}

const endNightWitchPhase = 'Witches, please close your eyes.';

Future<void> speakEndNightWitchPhase(Narrator narrator) =>
    _sayAndWait(narrator, endNightWitchPhase);

const constableStart =
    'Constable, please open your eyes and tap any player to save. You may not save yourself.';
const constableEnd = 'Constable, please close your eyes.';
const nightEnd = 'Everyone, open your eyes. Confess before the timer runs out!';

/// Sends the last player who was awake back to sleep with [lastLine], then
/// wakes everyone.
Future<void> speakEndNightPhase(
  Narrator narrator, {
  required String lastLine,
}) async {
  await _sayAndWait(narrator, lastLine);
  await _sayAndWait(narrator, nightEnd);
}
