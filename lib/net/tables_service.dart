import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:witch_hunt_flutter/net/net.dart';

/// Where tables are kept. On the web that's the site itself.
class TablesService {
  TablesService({required this.net, Uri? site})
    : site = site ?? _configured ?? Uri.base.resolve('/');

  static final Uri? _configured = const String.fromEnvironment('SITE') == ''
      ? null
      : Uri.parse(const String.fromEnvironment('SITE'));

  final Net net;
  final Uri site;

  static final RegExp _code = RegExp(r'^[B-DF-HJ-NPR-TV-XZ]{5}$');

  /// Reads a code the way people type it, or returns null if it can't be one.
  static String? readCode(String text) {
    final code = text.toUpperCase().replaceAll(RegExp('[^A-Z]'), '');
    return _code.hasMatch(code) ? code : null;
  }

  Future<({String code, String key})> open() async {
    final answer = await net
        .post(site.resolve('/tables'))
        .timeout(const Duration(seconds: 12));
    if (jsonDecode(answer) case {
      'code': final String code,
      'key': final String key,
    }) {
      return (code: code, key: key);
    }
    throw FormatException('Unexpected answer', answer);
  }

  Uri hostAddress(String code, String key) => _socket(code, {'key': key});

  Uri guestAddress(String code, String guest) =>
      _socket(code, {'guest': guest});

  Uri _socket(String code, Map<String, String> query) => site
      .resolve('/tables/$code')
      .replace(
        scheme: site.scheme == 'http' ? 'ws' : 'wss',
        queryParameters: query,
      );

  /// The address to open on another phone.
  Uri joinAddress(String code) => site.resolve('/$code');

  /// That address as people say it.
  String spokenAddress(String code) =>
      '${site.host}${kDebugMode && site.hasPort ? ':${site.port}' : ''}/$code';
}
