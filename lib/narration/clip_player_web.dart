import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;
import 'package:witch_hunt_flutter/narration/clip_player.dart';

/// Plays sounds with the browser's own audio element.
class PlatformClipPlayer implements ClipPlayer {
  // One element for every sound. Browsers only let a page make noise after a
  // tap, and on iPhones that permission belongs to the element.
  final web.HTMLAudioElement _audio = web.HTMLAudioElement()..preload = 'auto';

  /// The sounds, held in memory. They start at once, work offline, and don't
  /// depend on how the browser streams audio.
  final Map<String, String> _urls = {};
  Completer<void>? _playing;
  bool _isUnlocked = false;

  @override
  Future<void> prepare(List<String> assets, {required String first}) async {
    await Future.wait([
      for (final asset in assets)
        rootBundle.load(asset).then((data) {
          final bytes = Uint8List.sublistView(data);
          _urls[asset] = web.URL.createObjectURL(
            web.Blob(
              [bytes.toJS].toJS,
              web.BlobPropertyBag(type: 'audio/mpeg'),
            ),
          );
        }),
    ]);
    _audio
      ..onended = ((web.Event _) => _finish()).toJS
      ..onerror = ((JSAny? _) {
        _finish(StateError('The browser could not play this sound'));
      }).toJS
      ..src = _urls[first]!
      ..load();
  }

  @override
  void unlock() {
    if (_isUnlocked || _playing != null || _audio.src.isEmpty) return;
    // Starting a sound in answer to a tap is what counts. Nobody hears it.
    _audio.muted = true;
    _audio.play().toDart.then(
      (_) {
        _isUnlocked = true;
        if (_playing == null) _audio.pause();
        _audio.muted = false;
      },
      onError: (Object _) {
        _audio.muted = false;
      },
    );
  }

  @override
  Future<void> cue(String asset) async {
    if (_playing == null) _load(asset);
  }

  void _load(String asset) {
    final String url = _urls[asset]!;
    if (_audio.src != url) {
      _audio.src = url;
    } else if (_audio.currentTime != 0) {
      _audio.currentTime = 0;
    }
  }

  @override
  Future<void> play(String asset) async {
    _finish();
    final Completer<void> playing = _playing = Completer<void>();
    // Its error is also reported by the play() call below, if it comes first.
    playing.future.ignore();
    _load(asset);
    _audio.muted = false;
    await _audio.play().toDart;
    _isUnlocked = true;
    await playing.future;
  }

  @override
  Future<void> stop() async {
    _audio.pause();
    _finish();
  }

  void _finish([Object? error]) {
    final Completer<void>? playing = _playing;
    _playing = null;
    if (playing == null || playing.isCompleted) return;
    error == null ? playing.complete() : playing.completeError(error);
  }
}
