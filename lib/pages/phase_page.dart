import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/look/fuse.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/pages/phase_card.dart';
import 'package:witch_hunt_flutter/table/game_table.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// The Dawn, when the Witches give someone the Black Cat, and the Night, when
/// they choose a victim and the Constable saves someone.
class PhasePage extends StatelessWidget {
  const PhasePage({
    super.key,
    required this.table,
    required this.host,
    required this.scene,
  });

  final GameTable table;
  final HostTable? host;
  final PhaseScene scene;

  bool get _isDawn => scene.phase == Phase.dawn;

  @override
  Widget build(BuildContext context) {
    final Player? picked = table.town.find(scene.pickedId);

    return switch (scene.step) {
      PhaseStep.ready => _ready(),
      PhaseStep.closing => const PhaseCard(
        cut: Woodcut.eyeClosed,
        title: 'Close Your Eyes',
        words: 'All of you.',
      ),
      PhaseStep.witches when _isDawn => _choice(
        cut: Woodcut.cat,
        title: 'Witches',
        words: 'Who gets the Black Cat?',
        color: Salem.darkBlood,
        label: picked == null ? 'Choose together' : 'Give to ${picked.name}',
        canConfirm: picked != null,
      ),
      PhaseStep.witches => _choice(
        cut: Woodcut.skull,
        title: 'Witches',
        words: 'Who dies tonight?',
        color: Salem.darkBlood,
        label: picked == null ? 'Choose together' : 'Kill ${picked.name}',
        canConfirm: picked != null,
      ),
      PhaseStep.witchesClosing => const PhaseCard(
        cut: Woodcut.eyeClosed,
        title: 'Witches, Sleep',
        words: 'The Constable will wake in a moment.',
      ),
      PhaseStep.constable => _choice(
        cut: Woodcut.gavel,
        title: 'Constable',
        words: 'Who gets the Gavel? Not yourself.',
        color: Salem.darkBrass,
        label: picked == null ? 'Save nobody' : 'Save ${picked.name}',
        canConfirm: true,
      ),
      PhaseStep.waking => PhaseCard(
        cut: Woodcut.eyeClosed,
        title: _isDawn ? 'Witches, Sleep' : 'Hush',
        words: _isDawn
            ? 'The others will wake in a moment.'
            : 'Morning is almost here.',
      ),
      PhaseStep.revealed => PhaseCard(
        cut: Woodcut.cat,
        title: table.town.blackCat?.name ?? 'Nobody',
        words: 'has the Black Cat, and goes first.',
        button: host == null
            ? null
            : PrintedButton(label: 'To the Town', onPressed: host!.leave),
      ),
    };
  }

  Widget _ready() {
    final HostTable? host = this.host;
    return PhaseCard(
      cut: _isDawn ? Woodcut.sun : Woodcut.moon,
      title: _isDawn ? 'Dawn' : 'Night',
      words: host == null
          ? 'Hold your phone face-up, and get ready to close your eyes.'
          : _isDawn
          ? 'Look at your Tryal cards. Then lay this where everyone can reach it.'
          : 'Lay this where everyone can reach it.',
      onLeave: host?.leave,
      aboveButton: host == null ? null : const WindSwitch(),
      button: host == null
          ? null
          : PrintedButton(label: 'Begin', onPressed: host.start),
    );
  }

  Widget _choice({
    required Woodcut cut,
    required String title,
    required String words,
    required Color color,
    required String label,
    required bool canConfirm,
  }) {
    // A guest who can't pick, because they're dead or haven't said who they
    // are, still sees the same page. Otherwise their screen would look
    // different in the dark.
    final bool canPlay = table.town.players.any(table.canPick);
    return PhaseCard(
      cut: cut,
      title: title,
      words: words,
      choices: NightChoices(
        players: table.town.players,
        pickedId: scene.pickedId,
        color: color,
        canPick: table.canPick,
        onPick: table.pick,
      ),
      aboveButton: Fuse(key: ValueKey(scene.step), countdown: scene.countdown),
      button: PrintedButton(
        label: label,
        color: scene.pickedId == null ? null : color,
        onPressed: canPlay && canConfirm ? table.confirm : null,
      ),
    );
  }
}

/// Turns the wind on or off, before a phase begins.
class WindSwitch extends StatelessWidget {
  const WindSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();
    final TextTheme text = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Wind', style: text.titleMedium),
                Text('Hides the sound of moving.', style: text.bodySmall),
              ],
            ),
          ),
          Switch(
            value: game.hasWind,
            activeThumbColor: Salem.bone,
            activeTrackColor: Salem.darkBrass,
            inactiveThumbColor: Salem.faintBone,
            inactiveTrackColor: Colors.transparent,
            onChanged: (value) => game.hasWind = value,
          ),
        ],
      ),
    );
  }
}
