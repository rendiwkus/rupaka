/// Konstanta bisnis, kunci penyimpanan lokal, dan enum domain Rupaka.
abstract final class AppConstants {
  static const String appName = 'Rupaka';
  static const String appVersion = '1.1.0';
  static const String appTagline = 'Karya nyata. Lisensi jelas.';
  static const String appSubtitle =
      'Etalase karya digital Indonesia dengan lisensi transparan, QRIS langsung, dan sertifikat hak guna.';

  // Supabase Storage
  static const String storageBucket = 'rupaka-media';
  static const String avatarsFolder = 'avatars';
  static const String qrisFolder = 'qris';
  static const String previewsFolder = 'previews';
  static const String assetsFolder = 'assets';
  static const String paymentProofsFolder = 'payment-proofs';

  // Masa berlaku Signed URL (detik) sesuai docs/SDD.md
  static const int avatarSignedUrlSeconds = 86400;
  static const int previewSignedUrlSeconds = 86400;
  static const int qrisSignedUrlSeconds = 3600;
  static const int paymentProofSignedUrlSeconds = 300;
  static const int assetDownloadSignedUrlSeconds = 60;

  // Deep Link OAuth
  static const String oauthRedirectUrl = 'io.rupaka.app://login-callback/';

  // Batas validasi file & bisnis sesuai docs/SRS.md
  static const int maxImageSizeBytes = 5 * 1024 * 1024;
  static const int maxAssetFileSizeBytes = 25 * 1024 * 1024;
  static const int minPaidArtworkPrice = 1000;
  static const int minRejectionReasonLength = 5;
  static const int minReviewCommentLength = 5;
  static const int maxExploreCacheItems = 50;

  static const List<String> allowedImageExtensions = ['jpg', 'jpeg', 'png'];
  static const List<String> allowedAssetExtensions = [
    'png',
    'jpg',
    'jpeg',
    'pdf',
    'zip',
  ];

  // Kunci shared_preferences berversi sesuai docs/SDD.md Bagian 7 & UPDATE_SPEC.md
  static const String prefThemeModeKey = 'rupaka_theme_mode_v1';
  static const String prefWelcomeSeenKey = 'rupaka_welcome_seen_v1';
  static const String prefWelcomeShowcaseCacheKey =
      'rupaka_welcome_showcase_v1';
  static const String prefExploreCacheKey = 'rupaka_explore_cache_v1';
  static const String prefPublishDraftKey = 'rupaka_publish_draft_v1';
  static const String prefOfflineCertsKey = 'rupaka_offline_certs_v1';
}

/// 5 kategori resmi karya digital di Rupaka.
enum ArtworkCategory {
  ilustrasi('ilustrasi', 'Ilustrasi'),
  template('template', 'Template Desain'),
  fotografi('fotografi', 'Fotografi'),
  preset('preset', 'Preset'),
  ebook('ebook', 'E-Book');

  const ArtworkCategory(this.value, this.label);

  final String value;
  final String label;

  static ArtworkCategory fromValue(String? raw) {
    return ArtworkCategory.values.firstWhere(
      (item) => item.value == raw,
      orElse: () => ArtworkCategory.ilustrasi,
    );
  }
}

/// 3 tingkat lisensi resmi Rupaka sesuai aturan bisnis PRD.
enum LicenseType {
  personal(
    value: 'personal',
    label: 'Personal (Gratis)',
    shortLabel: 'Personal',
    summary: 'Gratis untuk penggunaan pribadi & portofolio non-komersial.',
  ),
  commercial(
    value: 'commercial',
    label: 'Komersial',
    shortLabel: 'Komersial',
    summary: 'Berbayar untuk proyek klien, produk, atau kampanye komersial.',
  ),
  exclusive(
    value: 'exclusive',
    label: 'Eksklusif (1x Jual)',
    shortLabel: 'Eksklusif',
    summary: 'Hanya untuk 1 pembeli. Karya otomatis Sold Out setelah disetujui.',
  );

  const LicenseType({
    required this.value,
    required this.label,
    required this.shortLabel,
    required this.summary,
  });

  final String value;
  final String label;
  final String shortLabel;
  final String summary;

  bool get isPaid => this != LicenseType.personal;

  static LicenseType fromValue(String? raw) {
    return LicenseType.values.firstWhere(
      (item) => item.value == raw,
      orElse: () => LicenseType.personal,
    );
  }
}

/// Status ketersediaan karya di katalog.
enum ArtworkStatus {
  active('active', 'Active'),
  soldOut('sold_out', 'Sold Out'),
  archived('archived', 'Archived');

  const ArtworkStatus(this.value, this.label);

  final String value;
  final String label;

  static ArtworkStatus fromValue(String? raw) {
    return ArtworkStatus.values.firstWhere(
      (item) => item.value == raw,
      orElse: () => ArtworkStatus.active,
    );
  }
}

/// Status verifikasi pesanan karya.
enum OrderStatus {
  pending('pending', 'Menunggu'),
  approved('approved', 'Disetujui'),
  rejected('rejected', 'Ditolak');

  const OrderStatus(this.value, this.label);

  final String value;
  final String label;

  static OrderStatus fromValue(String? raw) {
    return OrderStatus.values.firstWhere(
      (item) => item.value == raw,
      orElse: () => OrderStatus.pending,
    );
  }
}
