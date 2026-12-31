import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:witch_hunt_flutter/net/net.dart';

class PlatformNet implements Net {
  /// The service only listens to its own site, which a phone app has to name.
  static String _origin(Uri address) => address
      .replace(
        scheme: address.scheme.replaceFirst('ws', 'http'),
        path: '',
        query: '',
      )
      .origin;

  @override
  Future<String> post(Uri address) async {
    final client = HttpClient();
    try {
      final request = await client.postUrl(address);
      request.headers.set('origin', _origin(address));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      return body;
    } finally {
      client.close();
    }
  }

  @override
  Wire connect(
    Uri address, {
    required void Function() onOpen,
    required void Function(String text) onText,
    required void Function(int code, String reason) onClosed,
  }) {
    final wire = _NativeWire();
    unawaited(
      WebSocket.connect('$address', headers: {'origin': _origin(address)}).then(
        (socket) {
          if (wire.isClosed) return socket.close();
          wire.socket = socket;
          onOpen();
          socket.listen(
            (data) {
              if (data is String) onText(data);
            },
            onDone: () =>
                onClosed(socket.closeCode ?? 1006, socket.closeReason ?? ''),
          );
        },
        onError: (Object error) => onClosed(1006, '$error'),
      ),
    );
    return wire;
  }
}

class _NativeWire implements Wire {
  WebSocket? socket;
  bool isClosed = false;

  @override
  void send(String text) => socket?.add(text);

  @override
  void close() {
    isClosed = true;
    socket?.close();
  }
}
