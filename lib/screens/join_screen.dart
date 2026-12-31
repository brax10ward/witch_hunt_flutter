import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/device/device.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/game/store.dart';
import 'package:witch_hunt_flutter/look/paper_page.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';
import 'package:witch_hunt_flutter/net/tables_service.dart';
import 'package:witch_hunt_flutter/pages/scene_pages.dart';
import 'package:witch_hunt_flutter/pages/town_page.dart';
import 'package:witch_hunt_flutter/screens/rules_screen.dart';
import 'package:witch_hunt_flutter/table/guest_table.dart';
import 'package:witch_hunt_flutter/table/phone_name.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// Joins a table that another phone opened, and shows it.
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, this.code});

  static const routeName = '/join';

  /// From the link that was opened, if there was one.
  final String? code;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  GuestTable? table;
  late final AppLifecycleListener lifecycle;
  bool isWatching = false;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: () => table?.wake());
    if (widget.code case final code?) unawaited(join(code));
  }

  @override
  void dispose() {
    lifecycle.dispose();
    table?.dispose();
    super.dispose();
  }

  Future<void> join(String code) async {
    final store = context.read<Store>();
    final String phone = await readPhoneName(store);
    if (!mounted) return;
    unawaited(store.write(Memory.lastCode, code).catchError((_) {}));
    setState(() {
      table?.dispose();
      isWatching = false;
      table = GuestTable(
        service: context.read<TablesService>(),
        device: context.read<Device>(),
        narrator: context.read<Narrator>(),
        code: code,
        phone: phone,
      );
    });
  }

  void leave() {
    setState(() {
      table?.dispose();
      table = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final GuestTable? table = this.table;
    if (table == null) return _CodePage(onCode: join);

    return ListenableBuilder(
      listenable: table,
      builder: (context, _) {
        if (table.refusal case final reason?) {
          return _CodePage(
            onCode: join,
            message: switch (reason) {
              'no such table' => 'There’s no table at ${table.code}.',
              'closed' => 'The table was closed.',
              'full' => 'That table is full.',
              'replaced' => 'You opened the table somewhere else.',
              _ => 'The table couldn’t be joined.',
            },
          );
        }
        if (!table.hasTown) return _LookingPage(table: table, onLeave: leave);
        if (table.me == null && !isWatching && table.scene is TownScene) {
          return _SeatPage(
            table: table,
            onLeave: leave,
            onWatch: () {
              table.setSound(isOn: true);
              setState(() => isWatching = true);
            },
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            ScenePages(
              table: table,
              corners: [
                Corner(cut: Woodcut.moon, label: 'Leave', onPressed: leave),
                const Spacer(),
                Corner(
                  cut: Woodcut.bell,
                  label: table.hasSound ? 'Sound on' : 'Sound off',
                  isFaded: !table.hasSound,
                  onPressed: () => table.setSound(isOn: !table.hasSound),
                ),
                Corner(
                  cut: Woodcut.quill,
                  label: 'Not you?',
                  onPressed: () {
                    table.stand();
                    setState(() => isWatching = false);
                  },
                ),
                Corner(
                  cut: Woodcut.book,
                  label: 'Rules',
                  onPressed: () =>
                      Navigator.of(context).pushNamed(RulesScreen.routeName),
                ),
              ],
            ),
            if (!table.isLive) const _AwayBanner(),
          ],
        );
      },
    );
  }
}

/// Shown over the table while the phone that runs the game can't be reached.
class _AwayBanner extends StatelessWidget {
  const _AwayBanner();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        minimum: const EdgeInsets.all(28),
        child: Material(
          color: Salem.nightTile,
          shape: const BeveledRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              'Waiting for the phone in the middle…',
              style: Salem.dark.textTheme.bodyMedium,
            ),
          ),
        ),
      ),
    );
  }
}

class _LookingPage extends StatelessWidget {
  const _LookingPage({required this.table, required this.onLeave});

  final GuestTable table;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) => PaperPage(
    title: 'Table ${table.code}',
    backLabel: 'Leave',
    onBack: onLeave,
    builder: (context) => Text(
      'Finding the table…',
      style: Theme.of(context).textTheme.bodyLarge!
          .copyWith(fontStyle: FontStyle.italic),
    ),
  );
}

/// Asks for a table's code.
class _CodePage extends StatefulWidget {
  const _CodePage({required this.onCode, this.message});

  final ValueChanged<String> onCode;
  final String? message;

  @override
  State<_CodePage> createState() => _CodePageState();
}

class _CodePageState extends State<_CodePage> {
  final TextEditingController controller = TextEditingController();
  String? error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void submit() {
    final String? code = TablesService.readCode(controller.text);
    if (code == null) {
      setState(
        () => error = 'A code is five letters, with no vowels and no Q.',
      );
    } else {
      widget.onCode(code);
    }
  }

  @override
  Widget build(BuildContext context) => PaperPage(
    title: 'Join a Table',
    backLabel: 'Back to the cover',
    onBack: () => Navigator.of(context).maybePop(),
    builder: (context) {
      final TextTheme text = Theme.of(context).textTheme;
      return SingleChildScrollView(
        child: Column(
          children: [
            if (widget.message case final message?) ...[
              Text(
                message,
                style: text.bodyLarge!.copyWith(color: Salem.blood),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
            ],
            Text(
              'On the phone in the middle, tap Phones. Point this phone’s camera at the picture there, or type the code.',
              style: text.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: controller,
              autocorrect: false,
              enableSuggestions: false,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              style: text.displaySmall!.copyWith(letterSpacing: 6),
              decoration: InputDecoration(hintText: 'Code', errorText: error),
              onChanged: (_) {
                if (error != null) setState(() => error = null);
              },
              onSubmitted: (_) => submit(),
            ),
            const SizedBox(height: 22),
            PrintedButton(label: 'Join', onPressed: submit),
          ],
        ),
      );
    },
  );
}

/// Asks who this phone belongs to.
class _SeatPage extends StatefulWidget {
  const _SeatPage({
    required this.table,
    required this.onLeave,
    required this.onWatch,
  });

  final GuestTable table;
  final VoidCallback onLeave;
  final VoidCallback onWatch;

  @override
  State<_SeatPage> createState() => _SeatPageState();
}

class _SeatPageState extends State<_SeatPage> {
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void add() {
    if (controller.text.trim().isNotEmpty) {
      widget.table
        ..setSound(isOn: true)
        ..sitWithName(controller.text);
    }
  }

  @override
  Widget build(BuildContext context) => PaperPage(
    title: 'Who Are You?',
    backLabel: 'Leave',
    onBack: widget.onLeave,
    builder: (context) {
      final GuestTable table = widget.table;
      final TextTheme text = Theme.of(context).textTheme;
      final String? problem = switch (table.problem) {
        null => null,
        'taken' => 'That name is already playing. Add an initial.',
        'seated' => 'Someone else’s phone has that name.',
        'started' => 'The game has started, so nobody new can join.',
        _ => 'That didn’t work. Try again.',
      };

      return ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (!table.town.hasDawned)
            TextField(
              controller: controller,
              maxLength: Game.longestName,
              style: text.bodyLarge!.copyWith(fontSize: 24),
              decoration: InputDecoration(
                hintText: 'Write your name',
                counterText: '',
                suffixIcon: TextButton(
                  onPressed: add,
                  child: const Text('Join'),
                ),
              ),
              onChanged: (_) => table.clearProblem(),
              onSubmitted: (_) => add(),
              textCapitalization: TextCapitalization.words,
            ),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                problem,
                style: text.bodyMedium!.copyWith(color: Salem.blood),
              ),
            ),
          if (table.town.players.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              table.town.hasDawned
                  ? 'Tap your name:'
                  : 'Or tap your name, if it’s here:',
              style: text.bodyLarge,
            ),
          ],
          for (final Player player in table.town.players)
            _SeatRow(
              player: player,
              isTaken: table.taken.contains(player.id),
              onTap: () => table
                ..setSound(isOn: true)
                ..sitAs(player),
            ),
          const SizedBox(height: 14),
          Center(
            child: TextButton(
              onPressed: widget.onWatch,
              child: const Text('Just watch'),
            ),
          ),
        ],
      );
    },
  );
}

class _SeatRow extends StatelessWidget {
  const _SeatRow({
    required this.player,
    required this.isTaken,
    required this.onTap,
  });

  final Player player;
  final bool isTaken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return InkWell(
      onTap: isTaken ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0x666B5638))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                player.name,
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge!.copyWith(
                  fontSize: 24,
                  color: isTaken ? Salem.fadedInk : null,
                ),
              ),
            ),
            if (isTaken)
              Text(
                'is here',
                style: text.bodyMedium!.copyWith(color: Salem.fadedInk),
              ),
          ],
        ),
      ),
    );
  }
}
