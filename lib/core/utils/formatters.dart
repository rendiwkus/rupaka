import 'package:intl/intl.dart';

/// Utilitas pemformatan Rupiah, tanggal Indonesia, ukuran file, dan jarak GPS.
abstract final class RupakaFormatters {
  static const List<String> _indonesianMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static final NumberFormat _rupiahNumber = NumberFormat.decimalPattern('id_ID');

  /// Format nominal Rupiah (misal `Rp 25.000`). Jika [zeroAsFree] true dan `0`, kembalikan `'Gratis'`.
  static String formatRupiah(int amount, {bool zeroAsFree = false}) {
    if (zeroAsFree && amount == 0) return 'Gratis';
    final formatted = _rupiahNumber.format(amount);
    return 'Rp $formatted';
  }

  /// Format tanggal singkat Bahasa Indonesia (misal `17 Des 2026`).
  static String formatDate(DateTime date) {
    final local = date.toLocal();
    final month = _indonesianMonths[local.month - 1];
    return '${local.day} $month ${local.year}';
  }

  /// Format tanggal dan jam Bahasa Indonesia (misal `17 Des 2026, 14:05`).
  static String formatDateTime(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${formatDate(local)}, $hour:$minute';
  }

  /// Format ukuran file ke satuan B / KB / MB.
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(kb >= 100 ? 0 : 1).replaceAll('.', ',')} KB';
    }
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(mb >= 10 ? 1 : 2).replaceAll('.', ',')} MB';
  }

  /// Format jarak Haversine sesuai docs/SDD.md Bagian 8:
  /// `< 1 km` -> `"< 1 km"`, `1–99.9 km` -> `"X,Y km"`, `>= 100 km` -> `"X km"`.
  static String formatDistanceKm(double km) {
    if (km < 1) return '< 1 km';
    if (km < 100) {
      return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
    }
    return '${km.round()} km';
  }
}
