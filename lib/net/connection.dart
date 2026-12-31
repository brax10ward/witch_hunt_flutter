import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:witch_hunt_flutter/net/net.dart';

/// Stays connected to a table, for as long as the table exists. Phones lose
/// their connection whenever the screen locks, so it reconnects by itself.
class Connection {
  Connection({
    required this.net,
    required this.address,
    required this.onMessage,
    required this.onChange,
    required this.onRefused,
  }) {
    _connect();
  }

  final Net net;
  final Uri address;
  final void Function(Map<String, Object?> message) onMessage;

  /// Called when the connection is made or lost.
  final void Function({required bool isConnected}) onChange;

  /// Called when there's no point in trying again.
  final void Function(String reason) onRefused;

  static const Duration _checkEvery = Duration(seconds: 20);
  static const Duration _patience = Duration(seconds: 6);

  Wire? _wire;
  bool _isOpen = false;
  bool _isDone = false;
  int _failures = 0;
  Timer? _retry;
  Timer? _check;
  Timer? _giveUp;

  bool get isConnected => _isOpen;

  final Stopwatch _sincePing = Stopwatch();
  final List<Duration> _roundTrips = [];

  /// How long a message takes to reach the table, judging by the quickest of
  /// the last few round trips.
  Duration get delay => _roundTrips.isEmpty
      ? const Duration(milliseconds: 40)
      : _roundTrips.reduce((a, b) => a < b ? a : b) ~/ 2;

  void send(Map<String, Object?> message) {
    if (_isOpen) _wire?.send(jsonEncode(message));
  }

  /// Checks right away, for when the app comes back to the front.
  void wake() {
    if (_isDone) return;
    if (_isOpen) {
      _ping();
    } else {
      _failures = 0;
      _connect();
    }
  }

  void close() {
    _isDone = true;
    _drop();
  }

  void _connect() {
    if (_isDone) return;
    _drop();
    late final Wire wire;
    bool isCurrent() => identical(wire, _wire) && !_isDone;

    // The wire can't call back before connect returns: sockets are slower.
    wire = net.connect(
      address,
      onOpen: () {
        if (!isCurrent()) return;
        _isOpen = true;
        _failures = 0;
        _giveUp?.cancel();
        _check = Timer.periodic(_checkEvery, (_) => _ping());
        _ping();
        onChange(isConnected: true);
      },
      onText: (text) {
        if (!isCurrent()) return;
        _giveUp?.cancel();
        if (text == 'pong') {
          _roundTrips.add(_sincePing.elapsed);
          if (_roundTrips.length > 5) _roundTrips.removeAt(0);
          return;
        }
        try {
          if (jsonDecode(text) case final Map<String, Object?> message) {
            onMessage(message);
          }
        } catch (error) {
          debugPrint('Connection: ignored a message: $error');
        }
      },
      onClosed: (code, reason) {
        if (!isCurrent()) return;
        // 4000 and up come from the table itself, and say why.
        if (code >= 4000 && code < 4008) {
          _isDone = true;
          _drop();
          onRefused(reason);
        } else {
          _lost();
        }
      },
    );
    _wire = wire;
    _giveUp = Timer(_patience, _lost);
  }

  void _ping() {
    _sincePing
      ..reset()
      ..start();
    _wire?.send('ping');
    _giveUp?.cancel();
    _giveUp = Timer(_patience, _lost);
  }

  void _lost() {
    final bool wasOpen = _isOpen;
    _drop();
    if (wasOpen) onChange(isConnected: false);
    if (_isDone) return;
    // Half a second, then longer and longer, up to eight seconds.
    final wait = Duration(
      milliseconds: 500 * pow(2, min(_failures, 4)).toInt(),
    );
    _failures++;
    _retry = Timer(wait, _connect);
  }

  void _drop() {
    _isOpen = false;
    _retry?.cancel();
    _check?.cancel();
    _giveUp?.cancel();
    final wire = _wire;
    _wire = null;
    wire?.close();
  }
}
