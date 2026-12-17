import 'dart:io';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/media_picker_service.dart';
import '../../../models/artwork_model.dart';
import '../../../models/order_model.dart';
import '../../../models/review_model.dart';

/// Paket data detail karya beserta Signed URL pratinjau, avatar, dan QRIS kreator.
class ArtworkDetailBundle {
  const ArtworkDetailBundle({
    required this.artwork,
    this.creatorAvatarSignedUrl,
    this.creatorQrisSignedUrl,
  });

  final ArtworkModel artwork;
  final String? creatorAvatarSignedUrl;
  final String? creatorQrisSignedUrl;
}

/// Repository modul Detail Karya & Checkout QRIS (`Screen -> Provider -> Repository`).
/// Seluruh query Supabase, RPC `claim_free_artwork`, dan upload Storage `rupaka-media`
/// diisolasi di kelas ini.
class DetailCheckoutRepository {
  const DetailCheckoutRepository();

  static final Random _secureRandom = Random.secure();

  String? get currentUserId {
    if (!SupabaseConfig.isInitialized) return null;
    return SupabaseConfig.client.auth.currentUser?.id;
  }

  /// T16: Ambil detail `artworks` + `profiles` kreator + Signed URL pratinjau, avatar & QRIS.
  Future<ArtworkDetailBundle> fetchArtworkDetail(String artworkId) async {
    final row = await SupabaseConfig.client
        .from('artworks')
        .select(
          '*, profiles(full_name, username, avatar_url, city, qris_image_url)',
        )
        .eq('id', artworkId)
        .maybeSingle();

    if (row == null) {
      throw StateError('Karya tidak ditemukan atau sudah tidak tersedia.');
    }

    final parsed = ArtworkModel.fromJson(Map<String, dynamic>.from(row));
    final signedUrls = await Future.wait([
      _createSignedUrlIfNeeded(
        parsed.previewUrl,
        AppConstants.previewSignedUrlSeconds,
      ),
      _createSignedUrlIfNeeded(
        parsed.creatorAvatarUrl,
        AppConstants.avatarSignedUrlSeconds,
      ),
      _createSignedUrlIfNeeded(
        parsed.creatorQrisImageUrl,
        AppConstants.qrisSignedUrlSeconds,
      ),
    ]);

    return ArtworkDetailBundle(
      artwork: parsed.copyWith(previewSignedUrl: signedUrls[0]),
      creatorAvatarSignedUrl: signedUrls[1],
      creatorQrisSignedUrl: signedUrls[2],
    );
  }

  /// T16: Cek status pesanan pengguna login pada karya ini (`approved` diprioritaskan).
  Future<OrderModel?> fetchUserOrderStatus(
    String artworkId,
    String buyerId,
  ) async {
    final rows = await SupabaseConfig.client
        .from('orders')
        .select()
        .eq('artwork_id', artworkId)
        .eq('buyer_id', buyerId)
        .order('created_at', ascending: false);

    final orders = (rows as List<dynamic>)
        .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    if (orders.isEmpty) return null;
    for (final order in orders) {
      if (order.isApproved) return order;
    }
    for (final order in orders) {
      if (order.isPending) return order;
    }
    return orders.first;
  }

  /// T16 & T17: Ambil daftar ulasan pembeli terverifikasi + nama pembeli.
  Future<List<ReviewModel>> fetchArtworkReviews(String artworkId) async {
    final rows = await SupabaseConfig.client
        .from('reviews')
        .select('*, profiles(full_name, username, avatar_url)')
        .eq('artwork_id', artworkId)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((e) => ReviewModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// T18: Klaim karya gratis (`personal`) WAJIB melalui RPC `claim_free_artwork`.
  Future<OrderModel> claimFreeArtwork(String artworkId) async {
    final result = await SupabaseConfig.client.rpc<dynamic>(
      'claim_free_artwork',
      params: {'p_artwork_id': artworkId},
    );

    if (result is Map<String, dynamic>) {
      return OrderModel.fromJson(result);
    }
    if (result is Map) {
      return OrderModel.fromJson(Map<String, dynamic>.from(result));
    }
    if (result is List && result.isNotEmpty && result.first is Map) {
      return OrderModel.fromJson(
        Map<String, dynamic>.from(result.first as Map),
      );
    }
    throw StateError('Respon klaim lisensi tidak valid.');
  }

  /// T18: Rekomendasi maksimal 4 karya berbayar `active` milik kreator yang sama.
  Future<List<ArtworkModel>> fetchCreatorPaidRecommendations({
    required String creatorId,
    required String excludeArtworkId,
  }) async {
    final rows = await SupabaseConfig.client
        .from('artworks')
        .select(
          '*, profiles(full_name, username, avatar_url, city, qris_image_url)',
        )
        .eq('creator_id', creatorId)
        .eq('status', ArtworkStatus.active.value)
        .inFilter('license_type', [
          LicenseType.commercial.value,
          LicenseType.exclusive.value,
        ])
        .neq('id', excludeArtworkId)
        .order('created_at', ascending: false)
        .limit(4);

    final items = (rows as List<dynamic>)
        .map((e) => ArtworkModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final signedPreviews = await Future.wait(
      items.map(
        (item) => _createSignedUrlIfNeeded(
          item.previewUrl,
          AppConstants.previewSignedUrlSeconds,
        ),
      ),
    );

    return [
      for (var i = 0; i < items.length; i++)
        items[i].copyWith(previewSignedUrl: signedPreviews[i]),
    ];
  }

  /// T19: Unggah bukti transfer QRIS ke `payment-proofs/{orderId}/{fileName}`
  /// lalu buat order `pending`.
  Future<OrderModel> submitPaidOrder({
    required ArtworkModel artwork,
    required File proofImage,
    String? proofFileName,
  }) async {
    final buyerId = currentUserId;
    if (buyerId == null) {
      throw StateError('Anda harus masuk terlebih dahulu untuk melanjutkan.');
    }
    if (!artwork.isActive) {
      throw StateError('Karya ini sudah tidak tersedia untuk dibeli.');
    }
    if (!artwork.licenseEnum.isPaid) {
      throw StateError('Karya gratis tidak memerlukan pembayaran QRIS.');
    }
    if (buyerId == artwork.creatorId) {
      throw StateError('Anda tidak dapat membeli karya Anda sendiri.');
    }
    if ((artwork.creatorQrisImageUrl ?? '').trim().isEmpty) {
      throw StateError('Kreator belum melengkapi QRIS pembayaran.');
    }

    final rawName = (proofFileName != null && proofFileName.trim().isNotEmpty)
        ? proofFileName.trim()
        : proofImage.path.split(RegExp(r'[/\\]')).last;
    final sizeBytes = await proofImage.length();
    final ext = MediaPickerService.validateImageFile(
      fileName: rawName,
      sizeBytes: sizeBytes,
    );

    final orderId = _generateUuidV4();
    final safeName = 'proof_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final storagePath = '${AppConstants.paymentProofsFolder}/$orderId/$safeName';

    final storage = SupabaseConfig.client.storage.from(
      AppConstants.storageBucket,
    );
    await storage.upload(
      storagePath,
      proofImage,
      fileOptions: FileOptions(
        contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
      ),
    );

    try {
      final inserted = await SupabaseConfig.client
          .from('orders')
          .insert({
            'id': orderId,
            'artwork_id': artwork.id,
            'buyer_id': buyerId,
            'creator_id': artwork.creatorId,
            'amount': artwork.price,
            'payment_proof_url': storagePath,
            'status': OrderStatus.pending.value,
          })
          .select()
          .single();

      return OrderModel.fromJson(Map<String, dynamic>.from(inserted));
    } catch (error) {
      // Hapus file bukti yang terlanjur terunggah jika insert order gagal.
      try {
        await storage.remove([storagePath]);
      } catch (_) {}
      rethrow;
    }
  }

  /// Ubah error Supabase/jaringan/validasi menjadi pesan Bahasa Indonesia yang jelas.
  String mapErrorMessage(Object error) {
    if (error is MediaValidationException) {
      return error.message;
    }
    if (error is StateError) {
      return error.message;
    }
    if (error is PostgrestException) {
      final msg = error.message.trim();
      if (msg.isNotEmpty) return msg;
      return 'Gagal memproses data di server. Coba lagi beberapa saat.';
    }
    if (error is StorageException) {
      return 'Gagal mengunggah atau memuat media dari server.';
    }
    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('clientexception')) {
      return 'Koneksi internet bermasalah. Periksa jaringan lalu coba lagi.';
    }
    return 'Terjadi kendala saat memproses permintaan. Silakan coba lagi.';
  }

  Future<String?> _createSignedUrlIfNeeded(String? path, int expiresIn) async {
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

  static String _generateUuidV4() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }
}
