import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/game/tryal_cards.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/name_grid.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/roomy.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/screens/players_screen.dart';
import 'package:witch_hunt_flutter/table/game_table.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';
import 'package:witch_hunt_flutter/table/town.dart';

const List<String> _numbers = [
  'none',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
];

String numberWord(int n) => n < _numbers.length ? _numbers[n] : '$n';

String _capital(String words) => words[0].toUpperCase() + words.substring(1);

/// The town by day: who's alive, who has the Black Cat, and what comes next.
class TownPage extends StatelessWidget {
  const TownPage({
    super.key,
    required this.table,
    required this.host,
    required this.corners,
  });

  final GameTable table;
  final HostTable? host;
  final List<Widget> corners;

  static String census(Town town) {
    final int living = town.livingCount;
    final int dead = town.players.length - living;
    if (town.players.isEmpty) return 'Nobody lives here yet.';
    if (dead == 0) return 'All ${numberWord(living)} are living.';
    return '${_capital(numberWord(living))} living, ${numberWord(dead)} dead.';
  }

  @override
  Widget build(BuildContext context) {
    return Parchment(
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Roomy(height: 480, child: Builder(builder: _page)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Town town = table.town;
    final HostTable? host = this.host;

    return Column(
      children: [
        // As wide as the page, or shrunk to fit if the corners need more.
        LayoutBuilder(
          builder: (_, space) => FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: space.maxWidth),
              child: IntrinsicWidth(child: Row(children: corners)),
            ),
          ),
        ),
        FittedBox(child: Text('The Town of Salem', style: text.displaySmall)),
        const Print(Woodcut.ornament, height: 24, color: Salem.fadedInk),
        Text(
          census(town),
          style: text.bodyLarge!.copyWith(
            fontStyle: FontStyle.italic,
            color: Salem.fadedInk,
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: NameGrid(
            players: town.players,
            tile: (player) => _NamePlate(
              player: player,
              hasBlackCat: player == town.blackCat,
              isMe: player == table.me,
              onTap: host == null
                  ? null
                  : () => showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: Salem.slip,
                      builder: (_) => _PlayerSheet(player: player),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (!town.hasDawned)
          _Deal(count: town.players.length)
        else if (host != null)
          const _ConstableRow(),
        const SizedBox(height: 12),
        if (host == null)
          _WhatNext(town: town, me: table.me)
        else
          _next(context, host, town),
      ],
    );
  }

  Widget _next(BuildContext context, HostTable host, Town town) {
    if (town.players.isEmpty) {
      return PrintedButton(
        label: 'Add the Players',
        onPressed: () =>
            Navigator.of(context).pushNamed(PlayersScreen.routeName),
      );
    }
    if (!town.hasDawned) {
      return PrintedButton(
        label: 'Begin the Dawn',
        onPressed: () => host.open(Phase.dawn),
      );
    }
    return PrintedButton(
      label: town.isNightUnfinished ? 'Finish the Night' : 'Let Night Fall',
      color: Salem.night,
      onPressed: town.livingCount == 0 ? null : () => host.open(Phase.night),
    );
  }
}

/// Tells a guest what the table is waiting for.
class _WhatNext extends StatelessWidget {
  const _WhatNext({required this.town, required this.me});

  final Town town;
  final Player? me;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Player? me = this.me;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            me == null
                ? 'You’re watching.'
                : me.isOut
                ? '${me.name}, you are dead.'
                : 'You are ${me.name}.',
            style: text.titleMedium,
            textAlign: TextAlign.center,
          ),
          Text(
            town.hasDawned
                ? 'The night begins on the phone in the middle.'
                : 'The Dawn begins on the phone in the middle.',
            style: text.bodyMedium!.copyWith(
              fontStyle: FontStyle.italic,
              color: Salem.fadedInk,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// A small picture with its name under it.
class Corner extends StatelessWidget {
  const Corner({
    super.key,
    required this.cut,
    required this.label,
    required this.onPressed,
    this.isFaded = false,
  });

  final Woodcut cut;
  final String label;
  final VoidCallback onPressed;
  final bool isFaded;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          children: [
            Opacity(opacity: isFaded ? .4 : 1, child: Print(cut, height: 28)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// A player's name on a slip of paper.
class _NamePlate extends StatelessWidget {
  const _NamePlate({
    required this.player,
    required this.hasBlackCat,
    required this.isMe,
    required this.onTap,
  });

  final Player player;
  final bool hasBlackCat;

  /// Whether this phone belongs to the player.
  final bool isMe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool isOut = player.isOut;
    final Color ink = isOut ? Salem.fadedInk.withValues(alpha: .75) : Salem.ink;

    return Semantics(
      button: onTap != null,
      label: [
        player.name,
        if (isMe) 'you',
        if (isOut) 'dead',
        if (hasBlackCat) 'has the Black Cat',
      ].join(', '),
      excludeSemantics: true,
      child: Material(
        color: isOut ? Colors.transparent : Salem.slip,
        elevation: isOut ? 0 : 1.5,
        shadowColor: const Color(0xFF3A2408),
        child: InkWell(
          onTap: onTap,
          child: CustomPaint(
            painter: CardBorder(
              color: isMe
                  ? Salem.blood
                  : ink.withValues(alpha: isOut ? .4 : .7),
              corner: 6,
              gap: 3,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        player.name,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 26,
                          color: ink,
                          decoration: isOut ? TextDecoration.lineThrough : null,
                          decorationThickness: 1.4,
                        ),
                      ),
                    ),
                  ),
                  if (isOut)
                    Print(Woodcut.skull, height: 24, color: ink)
                  else if (hasBlackCat)
                    const Print(Woodcut.cat, height: 38),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What can happen to a player by day.
class _PlayerSheet extends StatelessWidget {
  const _PlayerSheet({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final Game game = context.read<Game>();
    final TextTheme text = Theme.of(context).textTheme;
    final bool hasBlackCat = player == game.blackCat;

    ListTile choice(Woodcut cut, String label, VoidCallback change) => ListTile(
      leading: SizedBox(
        width: 48,
        child: Center(child: Print(cut, height: 28)),
      ),
      title: Text(label, style: text.bodyLarge),
      onTap: () {
        Navigator.of(context).pop();
        change();
      },
    );

    return SafeArea(
      minimum: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 18),
          Text(player.name, style: text.headlineMedium),
          const Print(Woodcut.ornament, height: 20, color: Salem.fadedInk),
          const SizedBox(height: 4),
          if (player.isOut)
            choice(
              Woodcut.sun,
              'Bring back to life',
              () => game.setOut(player, isOut: false),
            )
          else ...[
            choice(
              Woodcut.skull,
              'Mark as dead',
              () => game.setOut(player, isOut: true),
            ),
            if (hasBlackCat)
              choice(
                Woodcut.cat,
                'Take the Black Cat away',
                () => game.giveBlackCat(null),
              )
            else
              choice(
                Woodcut.cat,
                'Give the Black Cat',
                () => game.giveBlackCat(player),
              ),
          ],
        ],
      ),
    );
  }
}

/// The Tryal cards to deal before the game starts.
class _Deal extends StatelessWidget {
  const _Deal({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final TryalCards? cards = TryalCards.forPlayers(count);
    final TextTheme text = Theme.of(context).textTheme;

    if (count == 0) return const SizedBox.shrink();
    if (cards == null) {
      return Text(
        'The game is for four to twelve players.',
        style: text.bodyMedium!.copyWith(fontStyle: FontStyle.italic),
        textAlign: TextAlign.center,
      );
    }
    return Column(
      children: [
        Text(
          'Deal ${numberWord(cards.perPlayer)} Tryal cards to each player',
          style: text.titleMedium,
          textAlign: TextAlign.center,
        ),
        Text(
          '${cards.notWitch} Not a Witch, ${cards.witch} Witch, ${cards.constable} Constable',
          style: text.bodyMedium!.copyWith(color: Salem.fadedInk),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Whether the Constable still wakes at night.
class _ConstableRow extends StatelessWidget {
  const _ConstableRow();

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();
    final TextTheme text = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Row(
        children: [
          Print(
            Woodcut.gavel,
            height: 34,
            color: game.hasConstable ? Salem.ink : Salem.fadedInk,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('The Constable', style: text.titleMedium),
                Text(
                  game.hasConstable
                      ? 'Turn off once the card is revealed.'
                      : 'Revealed. Nobody wakes to save.',
                  style: text.bodySmall!.copyWith(color: Salem.fadedInk),
                ),
              ],
            ),
          ),
          Switch(
            value: game.hasConstable,
            activeThumbColor: Salem.slip,
            activeTrackColor: Salem.blood,
            inactiveThumbColor: Salem.fadedInk,
            inactiveTrackColor: Colors.transparent,
            onChanged: (value) => game.hasConstable = value,
          ),
        ],
      ),
    );
  }
}
