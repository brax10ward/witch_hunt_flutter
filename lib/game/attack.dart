import 'package:witch_hunt_flutter/game/player.dart';

/// What was chosen during a night, waiting for the confessions and the verdict.
class Attack {
  const Attack({required this.victim, this.saved});

  /// The player the witches chose to kill.
  final Player victim;

  /// The player the Constable gave the Gavel to, if there was one.
  final Player? saved;

  bool get stoppedByConstable => victim == saved;
}
