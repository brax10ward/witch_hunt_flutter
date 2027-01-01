import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/screens/join_screen.dart';
import 'package:witch_hunt_flutter/screens/players_screen.dart';
import 'package:witch_hunt_flutter/screens/table_screen.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

class CoverScreen extends StatefulWidget {
  const CoverScreen({super.key});

  static const routeName = '/';

  @override
  State<CoverScreen> createState() => _CoverScreenState();
}

class _CoverScreenState extends State<CoverScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Has the other pages' pictures ready before they're turned to.
    for (final asset in [
      'assets/textures/parchment.webp',
      'assets/textures/card.webp',
      for (final cut in Woodcut.values) cut.asset,
    ]) {
      precacheImage(AssetImage(asset), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final bool isWide = size.width > size.height * 1.15;

    return AnnotatedRegion(
      value: Salem.nightStatusBar,
      child: Theme(
        data: Salem.dark,
        child: Scaffold(
          backgroundColor: Salem.night,
          body: isWide
              ? Row(
                  children: [
                    Expanded(child: _picture(const Alignment(0, -.35))),
                    Expanded(child: _words(context, isWide: true)),
                  ],
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        // Squarer screens need the full height to show the whole moon.
                        heightFactor: size.aspectRatio > .6 ? 1 : .86,
                        widthFactor: 1,
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          // Fades the sky into the space behind the title.
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Salem.night, Color(0x000E0C0A)],
                              stops: [0, .16],
                            ),
                          ),
                          child: _picture(Alignment.bottomCenter),
                        ),
                      ),
                    ),
                    _words(context, isWide: false),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _picture(Alignment alignment) {
    return Image(
      image: const AssetImage('assets/art/cover.webp'),
      height: double.infinity,
      width: double.infinity,
      fit: BoxFit.cover,
      alignment: alignment,
      semanticLabel: 'A cat on the roof of an old house, under a full moon',
      frameBuilder: (_, child, frame, isReady) => isReady
          ? child
          : AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOut,
              child: child,
            ),
    );
  }

  Widget _words(BuildContext context, {required bool isWide}) {
    final Game game = context.watch<Game>();
    final TextTheme text = Theme.of(context).textTheme;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(28, 20, 28, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                child: Text(
                  'Witch Hunt',
                  style: text.displayLarge!.copyWith(
                    color: Salem.bone,
                    fontSize: 68,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'A companion for Salem 1692',
                style: text.bodyLarge!.copyWith(
                  color: Salem.dimBone,
                  fontStyle: FontStyle.italic,
                ),
              ),
              if (isWide) const SizedBox(height: 40) else const Spacer(),
              ..._choices(context, game),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _choices(BuildContext context, Game game) {
    void open(String routeName) => Navigator.of(context).pushNamed(routeName);

    final Widget joinButton = TextButton(
      style: TextButton.styleFrom(foregroundColor: Salem.dimBone),
      onPressed: () => open(JoinScreen.routeName),
      child: const Text('Join a table'),
    );

    if (game.players.isEmpty) {
      return [
        PrintedButton(
          label: 'Gather the Town',
          onPressed: () {
            open(TableScreen.routeName);
            open(PlayersScreen.routeName);
          },
        ),
        const SizedBox(height: 6),
        joinButton,
      ];
    }

    return [
      PrintedButton(
        label: game.attack == null ? 'Continue the Game' : 'Finish the Night',
        onPressed: () {
          open(TableScreen.routeName);
          if (game.attack != null) context.read<HostTable>().open(Phase.night);
        },
      ),
      const SizedBox(height: 6),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        children: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Salem.dimBone),
            onPressed: () async {
              final bool? isSure = await showDialog<bool>(
                context: context,
                builder: (_) =>
                    Theme(data: Salem.dark, child: const _NewGameDialog()),
              );
              if (isSure != true || !context.mounted) return;
              game.reset();
              open(TableScreen.routeName);
            },
            child: const Text('Start a new game'),
          ),
          joinButton,
        ],
      ),
    ];
  }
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
