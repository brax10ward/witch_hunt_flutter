import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

/// Time that's running out.
@immutable
class Countdown {
  Countdown(this.total, {Duration? left})
    : endsAt = clock.now().add(left ?? total);

  final Duration total;
  final DateTime endsAt;

  Duration get left {
    final left = endsAt.difference(clock.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// How much has passed, from 0 to 1.
  double get passed => 1 - left.inMilliseconds / total.inMilliseconds;

  // Sent as the time that's left, because phones' clocks don't agree.
  Map<String, Object?> toJson() => {
    'total': total.inMilliseconds,
    'left': left.inMilliseconds,
  };

  static Countdown? fromJson(Object? json) => switch (json) {
    {'total': final int total, 'left': final int left} when total > 0 =>
      Countdown(
        Duration(milliseconds: total),
        left: Duration(milliseconds: left),
      ),
    _ => null,
  };
}

enum Phase { dawn, night }

/// Where a phase has got to.
enum PhaseStep {
  /// Waiting for everyone to be ready.
  ready,

  /// Everyone closes their eyes.
  closing,

  /// The Witches choose.
  witches,

  /// The Witches go back to sleep, before the Constable wakes.
  witchesClosing,

  /// The Constable chooses.
  constable,

  /// Whoever was awake goes back to sleep, and then everyone wakes.
  waking,

  /// Everyone sees who has the Black Cat.
  revealed;

  bool get isChoosing => this == witches || this == constable;
}

/// Why the victim lives or dies.
enum Fate {
  dead,

  /// The Constable gave them the Gavel.
  gavel,

  /// They confessed, or have Asylum.
  spared,

  /// The app expected them to die, but the table knows better.
  corrected;

  bool get isDead => this == dead;
}

/// What the table is looking at. Every phone shows the same scene.
///
/// A scene never holds more than everyone is allowed to know. While the Witches
/// choose, it has their pick, which nobody else sees because their eyes are
/// closed. After that it's gone until the verdict.
@immutable
sealed class Scene {
  const Scene();

  Map<String, Object?> toJson();

  static Scene fromJson(Object? json) => switch (json) {
    {'is': 'town'} => const TownScene(),
    {
      'is': 'phase',
      'phase': final String phase,
      'step': final String step,
      'picked': final int? picked,
    } =>
      PhaseScene(
        phase: Phase.values.byName(phase),
        step: PhaseStep.values.byName(step),
        pickedId: picked,
        countdown: Countdown.fromJson(json['countdown']),
      ),
    {
      'is': 'confessions',
      'saved': final int? saved,
      'spared': final List<Object?> spared,
    } =>
      ConfessionScene(
        savedId: saved,
        sparedIds: {...spared.whereType<int>()},
        countdown:
            Countdown.fromJson(json['countdown']) ??
            (throw FormatException('No countdown', json)),
      ),
    {'is': 'verdict', 'victim': final int victim, 'fate': final String fate} =>
      VerdictScene(victimId: victim, fate: Fate.values.byName(fate)),
    _ => throw FormatException('Unexpected scene', json),
  };
}

/// The town by day.
class TownScene extends Scene {
  const TownScene();

  @override
  Map<String, Object?> toJson() => {'is': 'town'};
}

/// A step of the Dawn or the Night.
class PhaseScene extends Scene {
  const PhaseScene({
    required this.phase,
    required this.step,
    this.pickedId,
    this.countdown,
  });

  final Phase phase;
  final PhaseStep step;
  final int? pickedId;

  /// The time left to choose, once the narrator has finished asking.
  final Countdown? countdown;

  @override
  Map<String, Object?> toJson() => {
    'is': 'phase',
    'phase': phase.name,
    'step': step.name,
    'picked': pickedId,
    'countdown': ?countdown?.toJson(),
  };
}

/// The time to confess.
class ConfessionScene extends Scene {
  const ConfessionScene({
    required this.countdown,
    this.savedId,
    this.sparedIds = const {},
  });

  final Countdown countdown;
  final int? savedId;
  final Set<int> sparedIds;

  @override
  Map<String, Object?> toJson() => {
    'is': 'confessions',
    'saved': savedId,
    'spared': [...sparedIds],
    'countdown': countdown.toJson(),
  };
}

/// The Kill card turns over.
class VerdictScene extends Scene {
  const VerdictScene({required this.victimId, required this.fate});

  final int victimId;
  final Fate fate;

  @override
  Map<String, Object?> toJson() => {
    'is': 'verdict',
    'victim': victimId,
    'fate': fate.name,
  };
}
