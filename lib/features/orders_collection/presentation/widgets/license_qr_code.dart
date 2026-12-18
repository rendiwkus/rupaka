import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Matriks QR Code ISO/IEC 18004 Version 4-L (33×33 modul, 1 blok Reed-Solomon,
/// 80 codeword data + 20 codeword EC, kapasitas hingga 78 byte UTF-8).
///
/// shortcut: encoder QR pure-Dart mendukung payload hingga 78 byte (Version 4-L)
/// karena `pubspec.yaml` milik Anggota 1; ganti ke `qr_flutter` jika Ketua menambahkannya.
class QrMatrix {
  const QrMatrix({
    required this.size,
    required this.modules,
    required this.mask,
    required this.codewords,
  });

  static const int version = 4;
  static const int moduleCount = 21 + (version - 1) * 4; // 33
  static const int dataCodewords = 80;
  static const int ecCodewords = 20;
  static const int maxByteLength = 78;
  static const int quietZoneModules = 4;
  static const int _alignmentCenter = 26;

  final int size;
  final Uint8List modules;
  final int mask;
  final Uint8List codewords;

  bool isDark(int row, int col) => modules[row * size + col] != 0;

  /// Menghasilkan matriks QR Version 4-L untuk [text], atau `null` jika kosong
  /// atau melebihi [maxByteLength] byte UTF-8.
  static QrMatrix? encodeVersion4L(String text) {
    final payload = utf8.encode(text);
    if (payload.isEmpty || payload.length > maxByteLength) return null;

    final data = _buildDataCodewords(payload);
    final ec = _reedSolomonRemainder(data, _reedSolomonDivisor(ecCodewords));
    final all = Uint8List(dataCodewords + ecCodewords)
      ..setRange(0, dataCodewords, data)
      ..setRange(dataCodewords, dataCodewords + ecCodewords, ec);

    final base = Uint8List(moduleCount * moduleCount);
    final isFunction = Uint8List(moduleCount * moduleCount);
    _drawFunctionPatterns(base, isFunction);
    _placeCodewords(base, isFunction, all);

    var bestMask = 0;
    var bestPenalty = 1 << 30;
    late Uint8List bestModules;

    for (var mask = 0; mask < 8; mask++) {
      final candidate = Uint8List.fromList(base);
      _applyMask(candidate, isFunction, mask);
      _drawFormatBits(candidate, computeFormatBits(mask));
      final penalty = _computePenalty(candidate);
      if (penalty < bestPenalty) {
        bestPenalty = penalty;
        bestMask = mask;
        bestModules = candidate;
      }
    }

    return QrMatrix(
      size: moduleCount,
      modules: bestModules,
      mask: bestMask,
      codewords: all,
    );
  }

  /// Menghitung 15-bit format info BCH(15, 5) dengan mask `0x5412` untuk EC Level L (`01`).
  static int computeFormatBits(int mask) {
    final data = (1 << 3) | (mask & 7);
    var rem = data;
    for (var i = 0; i < 10; i++) {
      rem = (rem << 1) ^ ((rem >> 9) * 0x537);
    }
    return ((data << 10) | rem) ^ 0x5412;
  }

  static Uint8List _buildDataCodewords(List<int> payload) {
    final bits = <int>[];
    void appendBits(int value, int length) {
      for (var i = length - 1; i >= 0; i--) {
        bits.add((value >> i) & 1);
      }
    }

    appendBits(0x4, 4); // Mode Byte
    appendBits(payload.length, 8);
    for (final b in payload) {
      appendBits(b, 8);
    }

    const totalDataBits = dataCodewords * 8;
    final terminator = (totalDataBits - bits.length).clamp(0, 4);
    appendBits(0, terminator);
    while (bits.length % 8 != 0) {
      bits.add(0);
    }

    final out = Uint8List(dataCodewords);
    var outIndex = 0;
    for (var i = 0; i < bits.length; i += 8) {
      var byte = 0;
      for (var j = 0; j < 8; j++) {
        byte = (byte << 1) | bits[i + j];
      }
      out[outIndex++] = byte;
    }

    var pad = 0xEC;
    while (outIndex < dataCodewords) {
      out[outIndex++] = pad;
      pad = pad == 0xEC ? 0x11 : 0xEC;
    }
    return out;
  }

  static int gfMul(int x, int y) {
    var z = 0;
    for (var i = 7; i >= 0; i--) {
      z = (z << 1) ^ ((z >> 7) * 0x11D);
      z ^= ((y >> i) & 1) * x;
    }
    return z;
  }

  static Uint8List _reedSolomonDivisor(int degree) {
    final result = Uint8List(degree);
    result[degree - 1] = 1;
    var root = 1;
    for (var i = 0; i < degree; i++) {
      for (var j = 0; j < degree; j++) {
        result[j] = gfMul(result[j], root);
        if (j + 1 < degree) {
          result[j] ^= result[j + 1];
        }
      }
      root = gfMul(root, 0x02);
    }
    return result;
  }

  static Uint8List _reedSolomonRemainder(Uint8List data, Uint8List divisor) {
    final result = Uint8List(divisor.length);
    for (final b in data) {
      final factor = b ^ result[0];
      for (var i = 0; i < result.length - 1; i++) {
        result[i] = result[i + 1];
      }
      result[result.length - 1] = 0;
      for (var i = 0; i < result.length; i++) {
        result[i] ^= gfMul(divisor[i], factor);
      }
    }
    return result;
  }

  static void _setFunction(
    Uint8List modules,
    Uint8List isFunction,
    int row,
    int col,
    bool dark,
  ) {
    if (row < 0 || row >= moduleCount || col < 0 || col >= moduleCount) return;
    final idx = row * moduleCount + col;
    modules[idx] = dark ? 1 : 0;
    isFunction[idx] = 1;
  }

  static void _drawFunctionPatterns(Uint8List modules, Uint8List isFunction) {
    // Timing patterns
    for (var i = 0; i < moduleCount; i++) {
      _setFunction(modules, isFunction, 6, i, i.isEven);
      _setFunction(modules, isFunction, i, 6, i.isEven);
    }

    // 3 Finder patterns + separator 1 modul
    void drawFinder(int centerRow, int centerCol) {
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          final dist = dy.abs() > dx.abs() ? dy.abs() : dx.abs();
          final dark = dist != 2 && dist != 4;
          _setFunction(modules, isFunction, centerRow + dy, centerCol + dx, dark);
        }
      }
    }

    drawFinder(3, 3);
    drawFinder(3, moduleCount - 4);
    drawFinder(moduleCount - 4, 3);

    // Alignment pattern tunggal Version 4 di (26, 26)
    for (var dy = -2; dy <= 2; dy++) {
      for (var dx = -2; dx <= 2; dx++) {
        final dist = dy.abs() > dx.abs() ? dy.abs() : dx.abs();
        _setFunction(
          modules,
          isFunction,
          _alignmentCenter + dy,
          _alignmentCenter + dx,
          dist != 1,
        );
      }
    }

    // Reservasi area format info (diisi setelah masking) + dark module tetap (25, 8)
    for (var i = 0; i <= 5; i++) {
      _setFunction(modules, isFunction, i, 8, false);
    }
    _setFunction(modules, isFunction, 7, 8, false);
    _setFunction(modules, isFunction, 8, 8, false);
    _setFunction(modules, isFunction, 8, 7, false);
    for (var i = 9; i < 15; i++) {
      _setFunction(modules, isFunction, 8, 14 - i, false);
    }
    for (var i = 0; i < 8; i++) {
      _setFunction(modules, isFunction, 8, moduleCount - 1 - i, false);
    }
    for (var i = 8; i < 15; i++) {
      _setFunction(modules, isFunction, moduleCount - 15 + i, 8, false);
    }
    _setFunction(modules, isFunction, moduleCount - 8, 8, true);
  }

  static void _drawFormatBits(Uint8List modules, int bits) {
    bool bit(int i) => ((bits >> i) & 1) != 0;
    void setBit(int r, int c, bool dark) {
      modules[r * moduleCount + c] = dark ? 1 : 0;
    }

    for (var i = 0; i <= 5; i++) {
      setBit(i, 8, bit(i));
    }
    setBit(7, 8, bit(6));
    setBit(8, 8, bit(7));
    setBit(8, 7, bit(8));
    for (var i = 9; i < 15; i++) {
      setBit(8, 14 - i, bit(i));
    }
    for (var i = 0; i < 8; i++) {
      setBit(8, moduleCount - 1 - i, bit(i));
    }
    for (var i = 8; i < 15; i++) {
      setBit(moduleCount - 15 + i, 8, bit(i));
    }
    setBit(moduleCount - 8, 8, true);
  }

  static void _placeCodewords(
    Uint8List modules,
    Uint8List isFunction,
    Uint8List codewords,
  ) {
    var bitIndex = 0;
    final totalBits = codewords.length * 8;
    for (var right = moduleCount - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      final upward = ((right + 1) & 2) == 0;
      for (var vert = 0; vert < moduleCount; vert++) {
        final row = upward ? moduleCount - 1 - vert : vert;
        for (var j = 0; j < 2; j++) {
          final col = right - j;
          final idx = row * moduleCount + col;
          if (isFunction[idx] != 0) continue;
          var dark = false;
          if (bitIndex < totalBits) {
            dark = ((codewords[bitIndex >> 3] >> (7 - (bitIndex & 7))) & 1) != 0;
            bitIndex++;
          }
          modules[idx] = dark ? 1 : 0;
        }
      }
    }
  }

  static bool matchesMask(int mask, int row, int col) {
    return switch (mask) {
      0 => (row + col).isEven,
      1 => row.isEven,
      2 => col % 3 == 0,
      3 => (row + col) % 3 == 0,
      4 => (row ~/ 2 + col ~/ 3).isEven,
      5 => (row * col) % 2 + (row * col) % 3 == 0,
      6 => ((row * col) % 2 + (row * col) % 3).isEven,
      7 => ((row + col) % 2 + (row * col) % 3).isEven,
      _ => false,
    };
  }

  static void _applyMask(Uint8List modules, Uint8List isFunction, int mask) {
    for (var r = 0; r < moduleCount; r++) {
      for (var c = 0; c < moduleCount; c++) {
        final idx = r * moduleCount + c;
        if (isFunction[idx] == 0 && matchesMask(mask, r, c)) {
          modules[idx] ^= 1;
        }
      }
    }
  }

  static int _computePenalty(Uint8List modules) {
    var penalty = 0;

    // N1: 5+ modul berurutan berwarna sama (baris & kolom)
    for (var r = 0; r < moduleCount; r++) {
      var runColor = modules[r * moduleCount];
      var runLen = 1;
      for (var c = 1; c < moduleCount; c++) {
        final color = modules[r * moduleCount + c];
        if (color == runColor) {
          runLen++;
          if (runLen == 5) {
            penalty += 3;
          } else if (runLen > 5) {
            penalty += 1;
          }
        } else {
          runColor = color;
          runLen = 1;
        }
      }
    }
    for (var c = 0; c < moduleCount; c++) {
      var runColor = modules[c];
      var runLen = 1;
      for (var r = 1; r < moduleCount; r++) {
        final color = modules[r * moduleCount + c];
        if (color == runColor) {
          runLen++;
          if (runLen == 5) {
            penalty += 3;
          } else if (runLen > 5) {
            penalty += 1;
          }
        } else {
          runColor = color;
          runLen = 1;
        }
      }
    }

    // N2: blok 2×2 berwarna sama
    for (var r = 0; r < moduleCount - 1; r++) {
      for (var c = 0; c < moduleCount - 1; c++) {
        final color = modules[r * moduleCount + c];
        if (color == modules[r * moduleCount + c + 1] &&
            color == modules[(r + 1) * moduleCount + c] &&
            color == modules[(r + 1) * moduleCount + c + 1]) {
          penalty += 3;
        }
      }
    }

    // N4: keseimbangan rasio modul gelap terhadap 50%
    var darkCount = 0;
    for (final v in modules) {
      darkCount += v;
    }
    const total = moduleCount * moduleCount;
    final k = ((darkCount * 20 - total * 10).abs() + total - 1) ~/ total - 1;
    if (k > 0) penalty += k * 10;

    return penalty;
  }
}

/// Widget QR Code verifikasi lisensi dalam bingkai putih `#FFFFFF` (aman dipindai
/// pada Light Mode maupun Dark Mode) (U06).
class LicenseQrCode extends StatelessWidget {
  const LicenseQrCode({
    super.key,
    required this.data,
    required this.licenseCode,
    this.size = 164,
  });

  final String data;
  final String licenseCode;
  final double size;

  @override
  Widget build(BuildContext context) {
    final matrix = QrMatrix.encodeVersion4L(data);
    if (matrix == null) return const SizedBox.shrink();

    final colors = context.rupakaColors;

    return Semantics(
      image: true,
      label: 'QR Code verifikasi lisensi $licenseCode',
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.qrisSurface,
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          border: Border.all(color: colors.border),
        ),
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _QrMatrixPainter(
              matrix: matrix,
              foreground: AppColors.qrisFrameForeground,
              background: colors.qrisSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  const _QrMatrixPainter({
    required this.matrix,
    required this.foreground,
    required this.background,
  });

  final QrMatrix matrix;
  final Color foreground;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = background;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final fgPaint = Paint()..color = foreground;
    final totalUnits = matrix.size + QrMatrix.quietZoneModules * 2;
    final side = size.shortestSide;
    final moduleSize = side / totalUnits;
    final offsetX = (size.width - side) / 2;
    final offsetY = (size.height - side) / 2;

    for (var r = 0; r < matrix.size; r++) {
      for (var c = 0; c < matrix.size; c++) {
        if (!matrix.isDark(r, c)) continue;
        final left = offsetX + (c + QrMatrix.quietZoneModules) * moduleSize;
        final top = offsetY + (r + QrMatrix.quietZoneModules) * moduleSize;
        canvas.drawRect(
          Rect.fromLTWH(left, top, moduleSize + 0.25, moduleSize + 0.25),
          fgPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) {
    return oldDelegate.matrix.codewords != matrix.codewords ||
        oldDelegate.foreground != foreground ||
        oldDelegate.background != background;
  }
}
