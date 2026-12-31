import 'dart:js_interop';

import 'package:web/web.dart' as web;
import 'package:witch_hunt_flutter/net/net.dart';

class PlatformNet implements Net {
  PlatformNet() {
    // Browsers may keep a page that was left, with its connections. The table
    // should hear that it's gone.
    web.window.addEventListener(
      'pagehide',
      ((web.Event _) {
        for (final socket in [..._sockets]) {
          socket.close();
        }
      }).toJS,
    );
  }

  final Set<web.WebSocket> _sockets = {};

  @override
  Future<String> post(Uri address) async {
    final response = await web.window
        .fetch('$address'.toJS, web.RequestInit(method: 'POST'))
        .toDart;
    if (!response.ok) throw StateError('HTTP ${response.status}');
    return (await response.text().toDart).toDart;
  }

  @override
  Wire connect(
    Uri address, {
    required void Function() onOpen,
    required void Function(String text) onText,
    required void Function(int code, String reason) onClosed,
  }) {
    final socket = web.WebSocket('$address');
    _sockets.add(socket);
    socket
      ..onopen = ((web.Event _) => onOpen()).toJS
      ..onmessage = ((web.MessageEvent event) {
        final data = event.data;
        if (data.isA<JSString>()) onText((data as JSString).toDart);
      }).toJS
      ..onclose = ((web.CloseEvent event) {
        _sockets.remove(socket);
        onClosed(event.code, event.reason);
      }).toJS;
    return _WebWire(socket);
  }
}

class _WebWire implements Wire {
  _WebWire(this._socket);

  final web.WebSocket _socket;

  @override
  void send(String text) {
    if (_socket.readyState == web.WebSocket.OPEN) _socket.send(text.toJS);
  }

  @override
  void close() => _socket.close();
}
