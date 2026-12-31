import 'dart:async';

import 'package:witch_hunt_flutter/device/device.dart';
import 'package:witch_hunt_flutter/game/attack.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';
import 'package:witch_hunt_flutter/narration/pace.dart';
import 'package:witch_hunt_flutter/table/game_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';
import 'package:witch_hunt_flutter/table/town.dart';

/// Runs the game: the Dawn, the Night, the confessions and the verdict.
class HostTable extends GameTable {
  HostTable({
    required this.game,
    required this.narrator,
    required this.device,
  }) {
    game.addListener(notifyListeners);
  }

  static const Duration dawnTime = Duration(seconds: 20);
  static const Duration witchesTime = Duration(seconds: 30);
  static const Duration constableTime = Duration(seconds: 15);
  static const Duration confessionTime = Duration(seconds: 45);

  final Game game;
  final Narrator narrator;
  final Device device;

  Scene _scene = const TownScene();
  Timer? _timer;

  /// Whether the wind is blowing. Every phone with sound plays it.
  bool isWindy = false;

  // Kept out of the scene, which everyone can see.
  Player? _victim;

  /// Changes whenever the story is cut short, so that whatever was waiting for
  /// the narrator knows not to go on.
  int _story = 0;

  @override
  Town get town => Town.of(game);

  @override
  Scene get scene => _scene;

  @override
  Player? get me => null;

  @override
  void dispose() {
    game.removeListener(notifyListeners);
    _timer?.cancel();
    super.dispose();
  }

  void _show(Scene scene) {
    _timer?.cancel();
    _scene = scene;
    if (scene is TownScene) {
      device.letSleep();
    }
    notifyListeners();
  }

  void _stopWind() {
    isWindy = false;
    device.stopWind();
  }

  // --- Dawn and Night

  /// Opens the Dawn or the Night, or goes back to an unfinished night.
  void open(Phase phase) {
    device.keepAwake();
    if (phase == Phase.night && game.attack != null) return _hearConfessions();
    _show(PhaseScene(phase: phase, step: PhaseStep.ready));
  }

  /// Goes back to the town, whatever is happening.
  void leave() {
    _story++;
    _victim = null;
    narrator.hush();
    _stopWind();
    _show(const TownScene());
  }

  Future<void> start() async {
    final scene = _scene;
    if (scene is! PhaseScene || scene.step != PhaseStep.ready) return;
    final Phase phase = scene.phase;
    final int story = ++_story;

    if (game.hasWind) {
      isWindy = true;
      device.startWind();
    }
    _step(phase, PhaseStep.closing);
    await narrator.sayAndPause(Line.closeEyes);
    if (story != _story) return;
    await _ask(phase, PhaseStep.witches);
  }

  void _step(Phase phase, PhaseStep step) =>
      _show(PhaseScene(phase: phase, step: step));

  /// Asks the Witches or the Constable to choose, and then starts the clock.
  Future<void> _ask(Phase phase, PhaseStep step) async {
    final int story = _story;
    final (Line line, Duration time) = switch (step) {
      PhaseStep.constable => (Line.constableOpen, constableTime),
      _ when phase == Phase.dawn => (Line.giveBlackCat, dawnTime),
      _ => (Line.chooseVictim, witchesTime),
    };
    _step(phase, step);
    await narrator.say(line);

    final scene = _scene;
    if (story != _story || scene is! PhaseScene || scene.step != step) return;
    _show(
      PhaseScene(
        phase: phase,
        step: step,
        pickedId: scene.pickedId,
        countdown: Countdown(time),
      ),
    );
    _timer = Timer(time, confirm);
  }

  @override
  bool canPick(Player player) {
    final scene = _scene;
    return scene is PhaseScene &&
        scene.step.isChoosing &&
        game.players.any((p) => p == player && !p.isOut);
  }

  @override
  void pick(Player? player) {
    final scene = _scene;
    if (scene is! PhaseScene || !scene.step.isChoosing) return;
    if (player != null && !canPick(player)) return;
    // Not _show, which would stop the clock.
    _scene = PhaseScene(
      phase: scene.phase,
      step: scene.step,
      pickedId: player?.id,
      countdown: scene.countdown,
    );
    notifyListeners();
  }

  @override
  void confirm() {
    final scene = _scene;
    if (scene is! PhaseScene) return;
    final Player? picked = town.find(scene.pickedId);

    switch (scene.step) {
      case PhaseStep.witches when picked != null:
        if (scene.phase == Phase.dawn) {
          unawaited(_finishDawn(picked));
        } else {
          _victim = picked;
          unawaited(_finishWitches());
        }
      case PhaseStep.constable:
        // Works without a choice, so that the night can't get stuck if the
        // Constable turns out to be gone.
        unawaited(_wakeEveryone(after: Line.constableClose, saved: picked));
      default:
    }
  }

  Future<void> _finishDawn(Player blackCat) async {
    final int story = ++_story;
    // Saved before anything is said, so that closing the app can't lose it.
    game.finishDawn(blackCat);
    unawaited(narrator.hush());
    _step(Phase.dawn, PhaseStep.waking);
    await narrator.sayAndPause(Line.witchesClose);
    if (story != _story) return;
    await narrator.say(Line.openEyes);
    if (story != _story) return;
    _stopWind();
    _step(Phase.dawn, PhaseStep.revealed);
  }

  Future<void> _finishWitches() async {
    if (!game.hasConstable) return _wakeEveryone(after: Line.witchesClose);

    final int story = ++_story;
    unawaited(narrator.hush());
    _step(Phase.night, PhaseStep.witchesClosing);
    await narrator.sayAndPause(Line.witchesClose);
    if (story != _story) return;
    await _ask(Phase.night, PhaseStep.constable);
  }

  Future<void> _wakeEveryone({required Line after, Player? saved}) async {
    final int story = ++_story;
    // Shown first, so that a phone that joined never sees the day come early.
    unawaited(narrator.hush());
    _step(Phase.night, PhaseStep.waking);
    // Saved before anything is said, so that closing the app can't lose it.
    game.startConfessions(victim: _victim!, saved: saved);
    _victim = null;
    await narrator.sayAndPause(after);
    if (story != _story) return;
    await narrator.say(Line.confess);
    if (story != _story) return;
    _stopWind();
    _hearConfessions();
  }

  // --- Confessions and the verdict

  void _hearConfessions() {
    final Attack? attack = game.attack;
    if (attack == null) return leave();
    _show(_confessions(attack, Countdown(confessionTime)));
    _timer = Timer(confessionTime, turnCard);
  }

  ConfessionScene _confessions(Attack attack, Countdown countdown) =>
      ConfessionScene(
        countdown: countdown,
        savedId: attack.saved?.id,
        sparedIds: {for (final player in attack.spared) player.id},
      );

  @override
  bool canSpare(Player player) => true;

  @override
  void setSpared(Player player, {required bool isSpared}) {
    final scene = _scene;
    if (scene is! ConfessionScene) return;
    game.setSpared(player, isSpared: isSpared);
    final attack = game.attack;
    if (attack == null) return;
    _scene = _confessions(attack, scene.countdown);
    notifyListeners();
  }

  /// Turns over the Kill card.
  void turnCard() {
    final Attack? attack = game.attack;
    if (attack == null || _scene is! ConfessionScene) return;
    _show(
      VerdictScene(
        victimId: attack.victim.id,
        fate: attack.isDeadly
            ? Fate.dead
            : attack.stoppedByConstable
            ? Fate.gavel
            : Fate.spared,
      ),
    );
  }

  /// Turns the verdict around, when the table disagrees with the app.
  void correctVerdict() {
    final scene = _scene;
    final attack = game.attack;
    if (scene is! VerdictScene || attack == null) return;
    final Fate fate = switch (scene.fate) {
      Fate.dead when attack.stoppedByConstable => Fate.gavel,
      Fate.dead when attack.isDeadly => Fate.corrected,
      Fate.dead => Fate.spared,
      _ => Fate.dead,
    };
    _show(VerdictScene(victimId: scene.victimId, fate: fate));
  }

  void acceptVerdict() {
    final scene = _scene;
    if (scene is! VerdictScene) return;
    game.finishNight(isKilled: scene.fate.isDead);
    leave();
  }

  /// Forgets what was chosen, to run the night again.
  void restartNight() {
    game.restartNight();
    open(Phase.night);
  }
}
