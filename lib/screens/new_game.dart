import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';

/// Starts again with the same players, after asking. Answers whether it did.
Future<bool> startNewGame(BuildContext context) async {
  final Game game = context.read<Game>();
  final bool? isSure = await showDialog<bool>(
    context: context,
    builder: (_) => Theme(data: Salem.dark, child: const _NewGameDialog()),
  );
  if (isSure != true) return false;
  game.reset();
  return true;
}

class _NewGameDialog extends StatelessWidget {
  const _NewGameDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Salem.nightTile,
      icon: const Print(Woodcut.moon, height: 44, color: Salem.dimBone),
      title: const Text('Start a new game?'),
      content: const Text(
        'The players stay. Deaths, the Black Cat and any unfinished night are cleared.',
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep playing'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('New game'),
        ),
      ],
    );
  }
}
