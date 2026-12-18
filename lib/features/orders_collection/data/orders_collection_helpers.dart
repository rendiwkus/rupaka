import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';

/// Mengecek apakah error kemungkinan berasal dari gangguan koneksi / mode offline.
bool isLikelyOfflineError(Object error) {
  if (error is TimeoutException) return true;
  if (error is AuthRetryableFetchException) return true;
  final raw = error.toString().toLowerCase();
  return raw.contains('socketexception') ||
      raw.contains('failed host lookup') ||
      raw.contains('network is unreachable') ||
      raw.contains('connection refused') ||
      raw.contains('connection reset') ||
      raw.contains('connection closed') ||
      raw.contains('clientexception') ||
      raw.contains('timed out') ||
      raw.contains('xmlhttprequest') ||
      raw.contains('software caused connection abort');
}

/// Membuat Signed URL opsional untuk path relatif di bucket privat `rupaka-media`.
/// Mengembalikan `null` jika path kosong atau gagal ditandatangani agar satu file
/// rusak tidak menggagalkan seluruh daftar.
Future<String?> createOptionalSignedUrl(
  String? path, {
  required int expiresIn,
}) async {
  final trimmed = path?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  try {
    return await SupabaseConfig.client.storage
        .from(AppConstants.storageBucket)
        .createSignedUrl(trimmed, expiresIn);
  } catch (_) {
    return null;
  }
}

/// Batas panjang input sesuai migrasi `20261218144500_security_hardening.sql` (U01).
const int maxRejectionReasonLength = 500;
const int maxReviewCommentLength = 1000;

/// Memetakan error Supabase/jaringan/validasi menjadi pesan Bahasa Indonesia ramah.
String mapSupabaseFeatureError(
  Object error, {
  required String fallback,
  String? uniqueMessage,
  String? permissionMessage,
}) {
  if (error is ArgumentError) {
    return error.message?.toString() ?? fallback;
  }
  if (error is StateError) {
    return error.message;
  }
  if (error is PostgrestException) {
    if (error.code == '23505' && uniqueMessage != null) {
      return uniqueMessage;
    }
    if (error.code == '42501' && permissionMessage != null) {
      return permissionMessage;
    }
    if (error.code == '40P01') {
      return 'Terjadi antrean transaksi bersamaan. Silakan coba lagi.';
    }
    if (error.code == '22P02') {
      return 'Format data yang dikirim tidak valid.';
    }
    if (error.code == '23514') {
      final lower = error.message.toLowerCase();
      if (lower.contains('reviews_comment_max_length')) {
        return 'Komentar ulasan maksimal $maxReviewCommentLength karakter.';
      }
      if (lower.contains('orders_rejected_requires_reason')) {
        return 'Alasan penolakan wajib diisi '
            '${AppConstants.minRejectionReasonLength}–$maxRejectionReasonLength karakter.';
      }
      return 'Data tidak memenuhi aturan validasi server.';
    }
    if (isLikelyOfflineError(error)) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
    }
    final msg = error.message.trim();
    if (msg.isNotEmpty) return msg;
    return fallback;
  }
  if (error is StorageException) {
    if (error.statusCode == '403') {
      return permissionMessage ??
          'Anda tidak memiliki izin untuk mengakses file ini.';
    }
    if (error.statusCode == '404') {
      return 'File tidak ditemukan di penyimpanan.';
    }
    final msg = error.message.trim();
    if (msg.isNotEmpty) return msg;
    return fallback;
  }
  if (isLikelyOfflineError(error)) {
    return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
  }
  return fallback;
}
