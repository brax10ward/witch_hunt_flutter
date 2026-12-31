import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/device/device.dart';
import 'package:witch_hunt_flutter/look/paper_page.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/qr_code.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/open_table.dart';

/// Lets the other players join in on their own phones.
class PhonesScreen extends StatelessWidget {
  const PhonesScreen({super.key});

  static const routeName = '/phones';

  @override
  Widget build(BuildContext context) => PaperPage(
    title: 'Other Phones',
    builder: (context) {
      final OpenTable phones = context.watch<OpenTable>();
      final String? code = phones.code;
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: code == null
            ? _Closed(phones: phones)
            : _Open(phones: phones, code: code),
      );
    },
  );
}

class _Closed extends StatelessWidget {
  const _Closed({required this.phones});

  final OpenTable phones;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      children: [
        Text(
          'Everyone can follow the game on their own phone, choose from it at night, and confess on it.',
          style: text.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'This phone stays in charge, so keep it in the middle of the table. If you’d rather play with this phone alone, you don’t need any of this.',
          style: text.bodyMedium!.copyWith(color: Salem.fadedInk),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        PrintedButton(
          label: phones.isOpening ? 'Opening…' : 'Open the Table',
          onPressed: phones.isOpening ? null : phones.open,
        ),
        if (phones.hasFailed) ...[
          const SizedBox(height: 12),
          Text(
            'That didn’t work. Check that this phone is online, and try again.',
            style: text.bodyMedium!.copyWith(color: Salem.blood),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

class _Open extends StatelessWidget {
  const _Open({required this.phones, required this.code});

  final OpenTable phones;
  final String code;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Uri address = phones.service.joinAddress(code);
    final present = phones.present;
    final players = context.watch<HostTable>().town.players;

    return Column(
      children: [
        Text(
          'Point another phone’s camera at this:',
          style: text.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        QrCode(text: '$address', size: 210),
        const SizedBox(height: 14),
        Text('or open', style: text.bodyMedium),
        FittedBox(
          child: Text(
            phones.service.spokenAddress(code),
            style: text.bodyLarge!.copyWith(fontSize: 26),
          ),
        ),
        TextButton(
          onPressed: () => context.read<Device>().share(address),
          child: const Text('Send the link'),
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, color: Color(0x666B5638)),
        const SizedBox(height: 12),
        if (!phones.isConnected)
          Text(
            'Lost the connection. Trying again…',
            style: text.bodyMedium!.copyWith(color: Salem.blood),
          ),
        Text(
          present.isEmpty && phones.strangers == 0
              ? 'Nobody has joined yet.'
              : [
                  for (final player in players)
                    if (present.contains(player.id)) player.name,
                  if (phones.strangers > 0)
                    '${phones.strangers} still choosing a name',
                ].join(', '),
          style: text.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        TextButton(
          onPressed: phones.close,
          child: const Text('Send the phones away'),
        ),
      ],
    );
  }
}
