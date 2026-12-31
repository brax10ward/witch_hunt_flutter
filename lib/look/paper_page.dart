import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';

/// A page of paper with a title, and a way back to the town.
class PaperPage extends StatelessWidget {
  const PaperPage({super.key, required this.title, required this.builder});

  final String title;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return Parchment(
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Builder(
                builder: (context) => Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        child: const Text('Back to town'),
                      ),
                    ),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const Print(
                      Woodcut.ornament,
                      height: 24,
                      color: Salem.fadedInk,
                    ),
                    const SizedBox(height: 10),
                    Expanded(child: builder(context)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
