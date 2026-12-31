import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/tryal_cards.dart';
import 'package:witch_hunt_flutter/look/paper_page.dart';
import 'package:witch_hunt_flutter/look/salem.dart';

/// A short reminder of the rules, for settling questions during a game.
class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  static const routeName = '/rules';

  static const List<(String, List<String>)> _sections = [
    (
      'Who wins',
      [
        'Anyone who has held a Witch card at any point is a Witch until the end, even if the card has moved on.',
        'The town wins when every Witch card has been turned over.',
        'The Witches win when everyone left alive is a Witch.',
      ],
    ),
    (
      'On your turn',
      [
        'Either draw two cards, or play as many cards as you like on other players.',
        'Green cards are discarded once used. Blue cards stay in front of a player. Red cards are accusations.',
        'Black cards take effect as soon as they are drawn.',
        'You can’t play a card on yourself.',
      ],
    ),
    (
      'Accusations',
      [
        'Whoever plays the 7th accusation on a player turns over one of that player’s Tryal cards.',
        'That player’s red cards are then discarded. Extra accusations don’t carry over.',
      ],
    ),
    (
      'Death',
      [
        'A player dies when all their Tryal cards are face-up, when one of them says Witch, or when the Witches kill them at night.',
        'They discard their hand and blue cards, turn over their Tryal cards, and say whether they ever held a Witch card.',
      ],
    ),
    (
      'Dawn',
      [
        'Happens once, before the first turn. The Witches wake and give the Black Cat to any player, even one of themselves.',
        'The player with the Black Cat goes first.',
      ],
    ),
    (
      'Conspiracy',
      [
        'Whoever drew the card turns over one Tryal card of the player with the Black Cat, if someone has it.',
        'Then everyone takes a face-down Tryal card from the player on their left, all at once.',
      ],
    ),
    (
      'Night',
      [
        'Everyone who has ever held a Witch card wakes and picks a player to kill.',
        'The Constable wakes and gives the Gavel to anyone but themselves.',
        'Everyone wakes. Before time runs out, players can confess by turning over one of their own Tryal cards.',
        'The victim dies unless they have the Gavel, confessed, or have Asylum.',
        'Shuffle the discard pile into a new deck with Night at the bottom.',
      ],
    ),
    (
      'Easy to forget',
      [
        'Once the Constable card is revealed, nobody is the Constable for the rest of the game.',
        'If a matched player is killed at night, their match dies too, even if the match confessed or was saved.',
        'With only two players left, blue cards are out of the game.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PaperPage(title: 'Rules', builder: _page);
  }

  Widget _page(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final (String title, List<String> points) in _sections) ...[
          Text(
            title,
            style: textTheme.titleLarge!.copyWith(color: Salem.blood),
          ),
          const SizedBox(height: 4),
          for (final String point in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(point, style: textTheme.bodyLarge),
            ),
          const SizedBox(height: 14),
        ],
        Text(
          'Tryal cards to deal',
          style: textTheme.titleLarge!.copyWith(color: Salem.blood),
        ),
        const _DealTable(),
        const SizedBox(height: 16),
        Text(
          'This is a reminder based on the 3rd edition. Your rulebook has the final say.',
          style: textTheme.bodySmall!.copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}

class _DealTable extends StatelessWidget {
  const _DealTable();

  @override
  Widget build(BuildContext context) {
    TableRow row(List<String> cells, {TextStyle? style}) => TableRow(
      children: [
        for (final String cell in cells)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(cell, style: style, textAlign: TextAlign.center),
          ),
      ],
    );

    return Table(
      border: const TableBorder(
        horizontalInside: BorderSide(width: .5, color: Salem.fadedInk),
      ),
      defaultVerticalAlignment: TableCellVerticalAlignment.bottom,
      children: [
        row(const [
          'Players',
          'Not a Witch',
          'Witch',
          'Constable',
          'Each gets',
        ], style: Theme.of(context).textTheme.bodySmall),
        for (final TryalCards cards in TryalCards.all)
          row([
            '${cards.players}',
            '${cards.notWitch}',
            '${cards.witch}',
            '${cards.constable}',
            '${cards.perPlayer}',
          ]),
      ],
    );
  }
}
