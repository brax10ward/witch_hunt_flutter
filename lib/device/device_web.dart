import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;
import 'package:witch_hunt_flutter/device/device.dart';

class PlatformDevice implements Device {
  PlatformDevice() {
    unawaited(_loadWind());
    // The browser lets the screen sleep again whenever the page is hidden.
    web.document.addEventListener(
      'visibilitychange',
      ((web.Event _) {
        if (_isAwake && web.document.visibilityState == 'visible') _lock();
      }).toJS,
    );
  }

  final web.HTMLAudioElement _wind = web.HTMLAudioElement()
    ..loop = true
    ..preload = 'auto';

  bool _isAwake = false;
  web.WakeLockSentinel? _sentinel;

  Future<void> _loadWind() async {
    try {
      final ByteData data = await rootBundle.load('assets/voice/wind.mp3');
      _wind
        ..src = web.URL.createObjectURL(
          web.Blob(
            [Uint8List.sublistView(data).toJS].toJS,
            web.BlobPropertyBag(type: 'audio/mpeg'),
          ),
        )
        ..load();
    } catch (error) {
      debugPrint('Device: no wind: $error');
    }
  }

  @override
  void startWind() {
    if (_wind.src.isEmpty) return;
    _wind
      ..muted = false
      ..currentTime = 0;
    _wind.play().toDart.then(
      (_) {},
      onError: (Object error) => debugPrint('Device: no wind: $error'),
    );
  }

  @override
  void stopWind() => _wind.pause();

  @override
  void unlock() {
    if (_wind.src.isEmpty || !_wind.paused) return;
    // Starting a sound in answer to a tap is what counts. Nobody hears it.
    _wind.muted = true;
    _wind.play().toDart.then(
      (_) {
        if (_wind.muted) _wind.pause();
        _wind.muted = false;
      },
      onError: (Object _) {
        _wind.muted = false;
      },
    );
  }

  @override
  void keepAwake() {
    _isAwake = true;
    _lock();
  }

  Future<void> _lock() async {
    // Only secure (https) pages have this.
    if (!web.window.isSecureContext) return;
    try {
      final sentinel = await web.window.navigator.wakeLock
          .request('screen')
          .toDart;
      if (_isAwake) {
        _sentinel = sentinel;
      } else {
        await sentinel.release().toDart;
      }
    } catch (error) {
      debugPrint('Device: the screen may lock: $error');
    }
  }

  @override
  void share(Uri address) {
    final navigator = web.window.navigator;
    final data = web.ShareData(title: 'Witch Hunt', url: '$address');
    if (web.window.isSecureContext && navigator.has('share')) {
      // Rejects when the person changes their mind.
      navigator.share(data).toDart.ignore();
    } else {
      Clipboard.setData(ClipboardData(text: '$address')).ignore();
    }
  }

  @override
  void letSleep() {
    _isAwake = false;
    _sentinel?.release().toDart.ignore();
    _sentinel = null;
  }
}
