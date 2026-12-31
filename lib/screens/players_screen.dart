import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/drawer.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';

class PlayersScreen extends StatelessWidget {
  const PlayersScreen({super.key});

  static const routeName = '/players';

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            onPressed: FocusScope.of(context).unfocus,
            icon: const Icon(Icons.check),
            tooltip: 'Close the keyboard',
          ),
        ],
        title: const Text('Players'),
      ),
      body: Column(
        children: [
          const Material(color: Colors.white, child: AddPlayerField()),
          Expanded(
            child: ListView(
              children: [
                for (final Player player in game.players)
                  _PlayerRow(key: ValueKey(player.id), player: player),
              ],
            ),
          ),
        ],
      ),
      drawer: const MainDrawer(),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({super.key, required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final Game game = context.read<Game>();

    return ListTile(
      title: Text(
        player.name,
        style: player.isOut
            ? const TextStyle(
                color: Colors.black45,
                decoration: TextDecoration.lineThrough,
              )
            : null,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => game.setOut(player, isOut: !player.isOut),
            child: Text(player.isOut ? 'Bring back' : 'Mark dead'),
          ),
          IconButton(
            onPressed: () => game.removePlayer(player),
            icon: const Icon(CupertinoIcons.xmark_circle_fill),
            tooltip: 'Remove ${player.name}',
          ),
        ],
      ),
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

  void add(String name) {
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
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: 'Add Player',
          errorText: error,
          errorMaxLines: 2,
        ),
        focusNode: focusNode,
        onChanged: (_) {
          if (error != null) setState(() => error = null);
        },
        onSubmitted: add,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.send,
      ),
    );
  }
}
