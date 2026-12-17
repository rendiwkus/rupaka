import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../models/artwork_asset_model.dart';
import '../../../models/order_model.dart';
import 'orders_collection_helpers.dart';

/// Snapshot sertifikat lisensi yang disimpan lokal pada `rupaka_offline_certs_v1`
/// sesuai kontrak `docs/SDD.md` Bagian 7 agar tetap dapat dibuka saat offline.
class OfflineCertificate {
  const OfflineCertificate({
    required this.orderId,
    required this.licenseCode,
    required this.artworkTitle,
    required this.creatorName,
    required this.buyerName,
    required this.licenseType,
    this.verifiedAt,
    this.previewSignedUrl,
    this.artworkId,
    this.buyerId,
    this.creatorId,
  });

  final String orderId;
  final String licenseCode;
  final String artworkTitle;
  final String creatorName;
  final String buyerName;
  final String licenseType;
  final DateTime? verifiedAt;
  final String? previewSignedUrl;

  // Field opsional tambahan untuk menjaga pemisahan cache antar-akun & relasi order.
  final String? artworkId;
  final String? buyerId;
  final String? creatorId;

  LicenseType get licenseEnum => LicenseType.fromValue(licenseType);

  factory OfflineCertificate.fromOrder(
    OrderModel order, {
    String? fallbackBuyerName,
  }) {
    final resolvedBuyer = _firstNonEmpty([
      order.buyerName,
      fallbackBuyerName,
      'Pemegang Lisensi',
    ]);
    return OfflineCertificate(
      orderId: order.id,
      licenseCode: _firstNonEmpty([order.licenseCode, '-']),
      artworkTitle: _firstNonEmpty([order.artworkTitle, 'Karya Digital']),
      creatorName: _firstNonEmpty([order.creatorName, 'Kreator Rupaka']),
      buyerName: resolvedBuyer,
      licenseType: _firstNonEmpty([
        order.artworkLicenseType,
        order.amount == 0
            ? LicenseType.personal.value
            : LicenseType.commercial.value,
      ]),
      verifiedAt: order.verifiedAt ?? order.createdAt,
      previewSignedUrl: order.previewSignedUrl,
      artworkId: order.artworkId.isNotEmpty ? order.artworkId : null,
      buyerId: order.buyerId.isNotEmpty ? order.buyerId : null,
      creatorId: order.creatorId.isNotEmpty ? order.creatorId : null,
    );
  }

  factory OfflineCertificate.fromJson(Map<String, dynamic> json) {
    final rawVerified = json['verifiedAt']?.toString();
    return OfflineCertificate(
      orderId: (json['orderId'] ?? '').toString(),
      licenseCode: (json['licenseCode'] ?? '-').toString(),
      artworkTitle: (json['artworkTitle'] ?? 'Karya Digital').toString(),
      creatorName: (json['creatorName'] ?? 'Kreator Rupaka').toString(),
      buyerName: (json['buyerName'] ?? 'Pemegang Lisensi').toString(),
      licenseType:
          (json['licenseType'] ?? LicenseType.personal.value).toString(),
      verifiedAt: rawVerified != null && rawVerified.isNotEmpty
          ? DateTime.tryParse(rawVerified)
          : null,
      previewSignedUrl: json['previewSignedUrl'] as String?,
      artworkId: json['artworkId'] as String?,
      buyerId: json['buyerId'] as String?,
      creatorId: json['creatorId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'licenseCode': licenseCode,
      'artworkTitle': artworkTitle,
      'creatorName': creatorName,
      'buyerName': buyerName,
      'licenseType': licenseType,
      'verifiedAt': verifiedAt?.toIso8601String(),
      'previewSignedUrl': previewSignedUrl,
      if (artworkId != null) 'artworkId': artworkId,
      if (buyerId != null) 'buyerId': buyerId,
      if (creatorId != null) 'creatorId': creatorId,
    };
  }

  OrderModel toOrderModel({required String buyerId}) {
    return OrderModel(
      id: orderId,
      artworkId: artworkId ?? '',
      buyerId: this.buyerId ?? buyerId,
      creatorId: creatorId ?? '',
      amount: 0,
      status: OrderStatus.approved.value,
      licenseCode: licenseCode,
      verifiedAt: verifiedAt,
      artworkTitle: artworkTitle,
      artworkLicenseType: licenseType,
      creatorName: creatorName,
      buyerName: buyerName,
      previewSignedUrl: previewSignedUrl,
    );
  }

  static String _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }
}

/// Repository Koleksi Saya (RLS `artwork_assets` + Signed URL 60 detik)
/// serta cache Sertifikat Lisensi Offline (T23–T24).
class CollectionRepository {
  const CollectionRepository();

  /// Mengambil daftar pesanan berstatus `approved` milik pembeli beserta
  /// metadata karya, kreator, pembeli, dan Signed URL pratinjau.
  Future<List<OrderModel>> fetchMyCollection(String buyerId) async {
    final rows = await SupabaseConfig.client
        .from('orders')
        .select(
          '*, artworks(title, license_type, status, preview_url), '
          'creator:profiles!orders_creator_id_fkey(full_name, username), '
          'buyer:profiles!orders_buyer_id_fkey(full_name, username)',
        )
        .eq('buyer_id', buyerId)
        .eq('status', OrderStatus.approved.value)
        .order('verified_at', ascending: false)
        .order('created_at', ascending: false);

    final parsed = rows
        .map((row) => OrderModel.fromJson(Map<String, dynamic>.from(row)))
        .toList();

    return Future.wait(
      parsed.map((order) async {
        final previewSigned = await createOptionalSignedUrl(
          order.artworkPreviewUrl,
          expiresIn: AppConstants.previewSignedUrlSeconds,
        );
        return order.copyWith(previewSignedUrl: previewSigned);
      }),
    );
  }

  /// Membaca `artwork_assets` (dikunci RLS hanya untuk pembeli `approved` / kreator)
  /// lalu menghasilkan Signed URL unduhan sementara selama 60 detik.
  Future<String> getSecureDownloadUrl(String artworkId) async {
    final row = await SupabaseConfig.client
        .from('artwork_assets')
        .select()
        .eq('artwork_id', artworkId)
        .maybeSingle();

    if (row == null) {
      throw StateError(
        'File asli tidak tersedia atau Anda belum memiliki akses terverifikasi untuk karya ini.',
      );
    }

    final asset = ArtworkAssetModel.fromJson(Map<String, dynamic>.from(row));
    final filePath = asset.fileUrl.trim();
    if (filePath.isEmpty) {
      throw StateError('Tautan file asli karya ini tidak valid.');
    }

    final fileName = asset.fileName.trim();
    return SupabaseConfig.client.storage
        .from(AppConstants.storageBucket)
        .createSignedUrl(
          filePath,
          AppConstants.assetDownloadSignedUrlSeconds,
          download: fileName.isNotEmpty
              ? DownloadBehavior.named(fileName)
              : DownloadBehavior.withOriginalName,
        );
  }

  /// Menyimpan snapshot koleksi `approved` ke `rupaka_offline_certs_v1`.
  Future<void> saveOfflineCertificates(
    List<OfflineCertificate> certificates,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(certificates.map((c) => c.toJson()).toList());
    await prefs.setString(AppConstants.prefOfflineCertsKey, encoded);
  }

  /// Memuat daftar sertifikat offline dari `rupaka_offline_certs_v1`.
  Future<List<OfflineCertificate>> loadOfflineCertificates({
    String? buyerId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.prefOfflineCertsKey);
    if (raw == null || raw.trim().isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (item) =>
                OfflineCertificate.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((cert) {
            if (cert.orderId.isEmpty) return false;
            if (buyerId != null &&
                cert.buyerId != null &&
                cert.buyerId!.isNotEmpty) {
              return cert.buyerId == buyerId;
            }
            return true;
          })
          .toList();
    } catch (_) {
      return const [];
    }
  }

  bool isOfflineError(Object error) => isLikelyOfflineError(error);

  String mapErrorMessage(Object error) {
    return mapSupabaseFeatureError(
      error,
      fallback: 'Gagal memuat koleksi karya. Silakan coba lagi.',
      permissionMessage:
          'Anda tidak memiliki akses terverifikasi untuk file karya ini.',
    );
  }
}
