import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/look/salem.dart';

/// Shows an address as a QR code that a phone's camera can open.
class QrCode extends StatelessWidget {
  const QrCode({super.key, required this.text, required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'QR code for $text',
      child: CustomPaint(
        size: Size.square(size),
        painter: _QrPainter(QrMatrix(text)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.matrix);

  final QrMatrix matrix;

  @override
  void paint(Canvas canvas, Size size) {
    // Cameras need an empty border, four squares wide.
    final double unit = size.width / (matrix.size + 8);
    final Paint ink = Paint()
      ..color = Salem.ink
      ..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, Paint()..color = Salem.slip);
    for (var y = 0; y < matrix.size; y++) {
      for (var x = 0; x < matrix.size; x++) {
        if (!matrix.isDark(x, y)) continue;
        canvas.drawRect(
          Rect.fromLTRB(
            ((x + 4) * unit).roundToDouble(),
            ((y + 4) * unit).roundToDouble(),
            ((x + 5) * unit).roundToDouble(),
            ((y + 5) * unit).roundToDouble(),
          ),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.matrix.text != matrix.text;
}

/// The squares of a QR code: versions 1 to 5 with the lowest error correction,
/// which is plenty for a web address on a screen.
@visibleForTesting
class QrMatrix {
  QrMatrix(this.text) {
    final bytes = utf8.encode(text);
    version = 1 + _dataBytes.indexWhere((room) => bytes.length + 2 <= room);
    if (version == 0) {
      throw ArgumentError.value(text, 'text', 'Too long for a QR code');
    }
    size = 17 + 4 * version;
    _dark = List.generate(size, (_) => List.filled(size, false));
    _isFixed = List.generate(size, (_) => List.filled(size, false));

    _drawPatterns();
    _drawData(_withCorrection(_encode(bytes)));

    var best = 0, fewest = 1 << 30;
    for (var mask = 0; mask < 8; mask++) {
      _applyMask(mask);
      _drawFormat(mask);
      final penalty = _penalty();
      if (penalty < fewest) (best, fewest) = (mask, penalty);
      _applyMask(mask); // Applying it twice takes it off again.
    }
    _applyMask(best);
    _drawFormat(best);
  }

  final String text;
  late final int version;
  late final int size;
  late final List<List<bool>> _dark;
  late final List<List<bool>> _isFixed;

  static const List<int> _dataBytes = [19, 34, 55, 80, 108];
  static const List<int> _correctionBytes = [7, 10, 15, 20, 26];

  bool isDark(int x, int y) => _dark[y][x];

  void _fix(int x, int y, bool dark) {
    if (x < 0 || y < 0 || x >= size || y >= size) return;
    _dark[y][x] = dark;
    _isFixed[y][x] = true;
  }

  void _drawPatterns() {
    for (var i = 0; i < size; i++) {
      _fix(6, i, i.isEven);
      _fix(i, 6, i.isEven);
    }
    void square(int cx, int cy, int reach, Set<int> light) {
      for (var dy = -reach; dy <= reach; dy++) {
        for (var dx = -reach; dx <= reach; dx++) {
          final ring = dx.abs() > dy.abs() ? dx.abs() : dy.abs();
          _fix(cx + dx, cy + dy, !light.contains(ring));
        }
      }
    }

    square(3, 3, 4, const {2, 4});
    square(size - 4, 3, 4, const {2, 4});
    square(3, size - 4, 4, const {2, 4});
    if (version > 1) square(size - 7, size - 7, 2, const {1});
    _drawFormat(0); // Keeps its place free.
  }

  void _drawFormat(int mask) {
    final data = 1 << 3 | mask; // 01 is the lowest error correction.
    var rest = data;
    for (var i = 0; i < 10; i++) {
      rest = (rest << 1) ^ ((rest >> 9) * 0x537);
    }
    final bits = (data << 10 | rest) ^ 0x5412;
    bool bit(int i) => (bits >> i) & 1 == 1;

    for (var i = 0; i <= 5; i++) {
      _fix(8, i, bit(i));
    }
    _fix(8, 7, bit(6));
    _fix(8, 8, bit(7));
    _fix(7, 8, bit(8));
    for (var i = 9; i < 15; i++) {
      _fix(14 - i, 8, bit(i));
    }
    for (var i = 0; i < 8; i++) {
      _fix(size - 1 - i, 8, bit(i));
    }
    for (var i = 8; i < 15; i++) {
      _fix(8, size - 15 + i, bit(i));
    }
    _fix(8, size - 8, true);
  }

  List<int> _encode(List<int> bytes) {
    final bits = <int>[];
    void add(int value, int length) {
      for (var i = length - 1; i >= 0; i--) {
        bits.add((value >> i) & 1);
      }
    }

    final room = _dataBytes[version - 1];
    add(4, 4); // Plain bytes.
    add(bytes.length, 8);
    for (final byte in bytes) {
      add(byte, 8);
    }
    add(0, 4);
    final data = [
      for (var i = 0; i + 8 <= bits.length; i += 8)
        bits.sublist(i, i + 8).fold(0, (byte, bit) => byte << 1 | bit),
    ];
    for (var pad = 0xEC; data.length < room; pad ^= 0xEC ^ 0x11) {
      data.add(pad);
    }
    return data;
  }

  static int _multiply(int a, int b) {
    var product = 0;
    for (var i = 7; i >= 0; i--) {
      product = (product << 1) ^ ((product >> 7) * 0x11D);
      product ^= ((b >> i) & 1) * a;
    }
    return product;
  }

  List<int> _withCorrection(List<int> data) {
    final count = _correctionBytes[version - 1];
    final divisor = List.filled(count, 0)..[count - 1] = 1;
    for (var i = 0, root = 1; i < count; i++, root = _multiply(root, 2)) {
      for (var j = 0; j < count; j++) {
        divisor[j] =
            _multiply(divisor[j], root) ^ (j + 1 < count ? divisor[j + 1] : 0);
      }
    }
    final rest = List.filled(count, 0, growable: true);
    for (final byte in data) {
      final factor = byte ^ rest.removeAt(0);
      rest.add(0);
      for (var i = 0; i < count; i++) {
        rest[i] ^= _multiply(divisor[i], factor);
      }
    }
    return [...data, ...rest];
  }

  void _drawData(List<int> bytes) {
    var i = 0;
    for (var right = size - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      for (var step = 0; step < size; step++) {
        for (var side = 0; side < 2; side++) {
          final x = right - side;
          final isUpward = (right + 1) & 2 == 0;
          final y = isUpward ? size - 1 - step : step;
          if (_isFixed[y][x]) continue;
          _dark[y][x] =
              i < bytes.length * 8 && (bytes[i >> 3] >> (7 - (i & 7))) & 1 == 1;
          i++;
        }
      }
    }
  }

  void _applyMask(int mask) {
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        if (_isFixed[y][x]) continue;
        final flip = switch (mask) {
          0 => (x + y) % 2 == 0,
          1 => y % 2 == 0,
          2 => x % 3 == 0,
          3 => (x + y) % 3 == 0,
          4 => (x ~/ 3 + y ~/ 2) % 2 == 0,
          5 => x * y % 2 + x * y % 3 == 0,
          6 => (x * y % 2 + x * y % 3) % 2 == 0,
          _ => ((x + y) % 2 + x * y % 3) % 2 == 0,
        };
        if (flip) _dark[y][x] = !_dark[y][x];
      }
    }
  }

  /// How hard this would be to read: long runs and solid blocks are bad.
  int _penalty() {
    var penalty = 0;
    for (final isRow in const [true, false]) {
      for (var a = 0; a < size; a++) {
        var run = 0;
        bool? last;
        for (var b = 0; b < size; b++) {
          final dark = isRow ? _dark[a][b] : _dark[b][a];
          run = dark == last ? run + 1 : 1;
          last = dark;
          if (run == 5) penalty += 3;
          if (run > 5) penalty++;
        }
      }
    }
    for (var y = 0; y + 1 < size; y++) {
      for (var x = 0; x + 1 < size; x++) {
        final dark = _dark[y][x];
        if (dark == _dark[y][x + 1] &&
            dark == _dark[y + 1][x] &&
            dark == _dark[y + 1][x + 1]) {
          penalty += 3;
        }
      }
    }
    return penalty;
  }
}
