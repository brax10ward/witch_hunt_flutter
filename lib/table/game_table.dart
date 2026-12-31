import 'package:flutter/foundation.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/table/scene.dart';
import 'package:witch_hunt_flutter/table/town.dart';

/// The game as one phone sees it, and what that phone can do.
///
/// The phone that runs the game has a HostTable. Phones that joined have a
/// GuestTable, which shows the same thing and passes taps along.
abstract class GameTable extends ChangeNotifier {
  Town get town;
  Scene get scene;

  /// The player this phone belongs to. The host's phone lies in the middle and
  /// belongs to everyone, so it has none.
  Player? get me;

  /// Whether this phone can mark [player] as safe during the confessions.
  bool canSpare(Player player);

  /// Whether [player] can be picked on this phone right now.
  bool canPick(Player player);

  /// Picks a player for the Witches or the Constable, or nobody.
  void pick(Player? player);

  /// Settles the pick, and moves on.
  void confirm();

  void setSpared(Player player, {required bool isSpared});
}
