import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/look/paper_page.dart';
import 'package:witch_hunt_flutter/look/salem.dart';

/// The names of everyone playing, as a written list.
class PlayersScreen extends StatelessWidget {
  const PlayersScreen({super.key});

  static const routeName = '/players';

  @override
  Widget build(BuildContext context) {
    return PaperPage(
      title: 'Townsfolk',
      builder: (context) {
        final List<Player> players = context.watch<Game>().players;

        return Column(
          children: [
            const AddPlayerField(),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: players.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: Color(0x666B5638)),
                itemBuilder: (_, i) => _PlayerRow(
                  key: ValueKey(players[i].id),
                  number: i + 1,
                  player: players[i],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({super.key, required this.number, required this.player});

  final int number;
  final Player player;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      children: [
        SizedBox(
          width: 34,
          child: Text(
            '$number.',
            style: text.bodyLarge!.copyWith(color: Salem.fadedInk),
          ),
        ),
        Expanded(
          child: Text(
            player.name,
            overflow: TextOverflow.ellipsis,
            style: text.bodyLarge!.copyWith(
              fontSize: 24,
              color: player.isOut ? Salem.fadedInk : null,
              decoration: player.isOut ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
        TextButton(
          onPressed: () => context.read<Game>().removePlayer(player),
          child: Text('Remove', semanticsLabel: 'Remove ${player.name}'),
        ),
      ],
    );
  }
}

class AddPlayerField extends StatefulWidget {
  const AddPlayerField({super.key});

  @override
  State<AddPlayerField> createState() => _AddPlayerFieldState();
}

class _AddPlayerFieldState extends State<AddPlayerField> {
  final TextEditingController controller = TextEditingController();
  final FocusNode focusNode = FocusNode();
  String? error;

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  void add() {
    final String name = controller.text;
    final NameProblem? problem = context.read<Game>().addPlayer(name);
    setState(() {
      error = problem == NameProblem.taken
          ? '${name.trim()} is already playing. Add an initial to tell them apart.'
          : null;
    });
    if (problem == null) controller.clear();
    focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLength: Game.longestName,
      focusNode: focusNode,
      style: Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 24),
      decoration: InputDecoration(
        hintText: 'Write a name',
        counterText: '',
        errorText: error,
        errorMaxLines: 2,
        suffixIcon: TextButton(onPressed: add, child: const Text('Add')),
      ),
      onChanged: (_) {
        if (error != null) setState(() => error = null);
      },
      onSubmitted: (_) => add(),
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
    );
  }
}
