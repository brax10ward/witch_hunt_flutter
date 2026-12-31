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
import 'package:witch_hunt_flutter/screens/dawn_screen.dart';
import 'package:witch_hunt_flutter/screens/night_screen.dart';
import 'package:witch_hunt_flutter/screens/players_screen.dart';
import 'package:witch_hunt_flutter/screens/rules_screen.dart';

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
class TownScreen extends StatelessWidget {
  const TownScreen({super.key});

  static const routeName = '/town';

  static String census(Game game) {
    final int living = game.livingCount;
    final int dead = game.players.length - living;
    if (game.players.isEmpty) return 'Nobody lives here yet.';
    if (dead == 0) return 'All ${numberWord(living)} are living.';
    return '${_capital(numberWord(living))} living, ${numberWord(dead)} dead.';
  }

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();

    return Parchment(
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Roomy(
                height: 480,
                child: Builder(builder: (context) => _page(context, game)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BuildContext context, Game game) {
    final TextTheme text = Theme.of(context).textTheme;
    void open(String routeName) => Navigator.of(context).pushNamed(routeName);

    return Column(
      children: [
        Row(
          children: [
            _Corner(
              cut: Woodcut.moon,
              label: 'Cover',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const Spacer(),
            _Corner(
              cut: Woodcut.quill,
              label: 'Names',
              onPressed: () => open(PlayersScreen.routeName),
            ),
            const SizedBox(width: 6),
            _Corner(
              cut: Woodcut.book,
              label: 'Rules',
              onPressed: () => open(RulesScreen.routeName),
            ),
          ],
        ),
        FittedBox(child: Text('The Town of Salem', style: text.displaySmall)),
        const Print(Woodcut.ornament, height: 24, color: Salem.fadedInk),
        Text(
          census(game),
          style: text.bodyLarge!.copyWith(
            fontStyle: FontStyle.italic,
            color: Salem.fadedInk,
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: NameGrid(
            players: game.players,
            tile: (player) => _NamePlate(
              player: player,
              hasBlackCat: player == game.blackCat,
              onTap: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: Salem.slip,
                builder: (_) => _PlayerSheet(player: player),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (game.hasDawned) const _ConstableRow() else _Deal(game: game),
        const SizedBox(height: 12),
        if (game.players.isEmpty)
          PrintedButton(
            label: 'Add the Players',
            onPressed: () => open(PlayersScreen.routeName),
          )
        else if (!game.hasDawned)
          PrintedButton(
            label: 'Begin the Dawn',
            onPressed: () => open(DawnScreen.routeName),
          )
        else
          PrintedButton(
            label: game.attack == null ? 'Let Night Fall' : 'Finish the Night',
            color: Salem.night,
            onPressed: game.livingCount == 0
                ? null
                : () => open(NightScreen.routeName),
          ),
      ],
    );
  }
}

/// A small picture with its name under it.
class _Corner extends StatelessWidget {
  const _Corner({
    required this.cut,
    required this.label,
    required this.onPressed,
  });

  final Woodcut cut;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Print(cut, height: 28),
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
    required this.onTap,
  });

  final Player player;
  final bool hasBlackCat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isOut = player.isOut;
    final Color ink = isOut ? Salem.fadedInk.withValues(alpha: .75) : Salem.ink;

    return Semantics(
      button: true,
      label: [
        player.name,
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
              color: ink.withValues(alpha: isOut ? .4 : .7),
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
  const _Deal({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    final int count = game.players.length;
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
