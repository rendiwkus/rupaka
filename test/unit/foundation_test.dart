import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/core/services/location_service.dart';
import 'package:project_uas_pemrograman_mobile/core/services/media_picker_service.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/theme_provider.dart';
import 'package:project_uas_pemrograman_mobile/core/utils/formatters.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_asset_model.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_model.dart';
import 'package:project_uas_pemrograman_mobile/models/order_model.dart';
import 'package:project_uas_pemrograman_mobile/models/profile_model.dart';
import 'package:project_uas_pemrograman_mobile/models/review_model.dart';

void main() {
  group('RupakaFormatters & LocationService', () {
    test('formatRupiah formats Indonesian currency and free label', () {
      expect(RupakaFormatters.formatRupiah(0, zeroAsFree: true), 'Gratis');
      expect(RupakaFormatters.formatRupiah(0), 'Rp 0');
      expect(RupakaFormatters.formatRupiah(25000), 'Rp 25.000');
      expect(RupakaFormatters.formatRupiah(1500000), 'Rp 1.500.000');
    });

    test('formatDistanceKm matches SDD specification', () {
      expect(RupakaFormatters.formatDistanceKm(0.4), '< 1 km');
      expect(RupakaFormatters.formatDistanceKm(2.43), '2,4 km');
      expect(RupakaFormatters.formatDistanceKm(120.4), '120 km');
    });

    test('calculateDistanceKm computes Singaraja to Denpasar accurately', () {
      const locationService = LocationService();
      // Singaraja (-8.1120, 115.0882) -> Denpasar (-8.6705, 115.2126) ≈ 63.6 km
      final km = locationService.calculateDistanceKm(
        -8.1120,
        115.0882,
        -8.6705,
        115.2126,
      );
      expect(km, greaterThan(60));
      expect(km, lessThan(68));
    });
  });

  group('MediaPickerService validation', () {
    test('accepts valid image <= 5MB and rejects invalid image', () {
      expect(
        MediaPickerService.validateImageFile(
          fileName: 'cover.png',
          sizeBytes: 2 * 1024 * 1024,
        ),
        'png',
      );
      expect(
        () => MediaPickerService.validateImageFile(
          fileName: 'cover.gif',
          sizeBytes: 1024,
        ),
        throwsA(isA<MediaValidationException>()),
      );
      expect(
        () => MediaPickerService.validateImageFile(
          fileName: 'huge.jpg',
          sizeBytes: AppConstants.maxImageSizeBytes + 1,
        ),
        throwsA(isA<MediaValidationException>()),
      );
    });

    test('accepts valid asset <= 25MB and rejects unsupported formats', () {
      expect(
        MediaPickerService.validateAssetFile(
          fileName: 'bundle.zip',
          sizeBytes: 10 * 1024 * 1024,
        ),
        'zip',
      );
      expect(
        MediaPickerService.validateAssetFile(
          fileName: 'guide.pdf',
          sizeBytes: 5 * 1024 * 1024,
        ),
        'pdf',
      );
      expect(
        () => MediaPickerService.validateAssetFile(
          fileName: 'malware.exe',
          sizeBytes: 2048,
        ),
        throwsA(isA<MediaValidationException>()),
      );
      expect(
        () => MediaPickerService.validateAssetFile(
          fileName: 'archive.zip',
          sizeBytes: AppConstants.maxAssetFileSizeBytes + 1,
        ),
        throwsA(isA<MediaValidationException>()),
      );
    });
  });

  group('Core Models JSON serialization', () {
    test('ProfileModel round-trip and copyWith', () {
      final profile = ProfileModel.fromJson({
        'id': 'u-1',
        'full_name': 'Rendi Wija Kusuma',
        'username': 'rendi_kus',
        'bio': 'Ilustrator Bali',
        'qris_image_url': 'qris/u-1/qris.png',
        'city': 'Singaraja',
      });
      expect(profile.hasQris, isTrue);
      expect(profile.toJson()['username'], 'rendi_kus');
      expect(profile.copyWith(city: 'Denpasar').city, 'Denpasar');
    });

    test('ArtworkModel parses joined profiles and enum helpers', () {
      final artwork = ArtworkModel.fromJson({
        'id': 'a-1',
        'creator_id': 'u-1',
        'title': 'Ilustrasi Barong Modern',
        'description': 'Vektor resolusi tinggi.',
        'category': 'ilustrasi',
        'license_type': 'exclusive',
        'price': 150000,
        'preview_url': 'previews/a-1/cover.png',
        'status': 'sold_out',
        'profiles': {
          'full_name': 'Rendi',
          'username': 'rendi_kus',
          'city': 'Singaraja',
        },
      });
      expect(artwork.categoryEnum, ArtworkCategory.ilustrasi);
      expect(artwork.licenseEnum, LicenseType.exclusive);
      expect(artwork.isSoldOut, isTrue);
      expect(artwork.creatorName, 'Rendi');
      expect(artwork.copyWith(status: 'active').isActive, isTrue);
    });

    test('ArtworkAssetModel, OrderModel, and ReviewModel parse cleanly', () {
      final asset = ArtworkAssetModel.fromJson({
        'id': 'as-1',
        'artwork_id': 'a-1',
        'file_url': 'assets/a-1/source.zip',
        'file_name': 'source.zip',
        'file_size_bytes': 4096,
      });
      expect(asset.fileName, 'source.zip');

      final order = OrderModel.fromJson({
        'id': 'o-1',
        'artwork_id': 'a-1',
        'buyer_id': 'u-2',
        'creator_id': 'u-1',
        'amount': 0,
        'status': 'approved',
        'license_code': 'RPK-2026-A7K9M2',
      });
      expect(order.isApproved, isTrue);
      expect(order.licenseCode, 'RPK-2026-A7K9M2');

      final review = ReviewModel.fromJson({
        'id': 'r-1',
        'artwork_id': 'a-1',
        'order_id': 'o-1',
        'buyer_id': 'u-2',
        'rating': 5,
        'comment': 'Karya sangat rapi dan siap pakai.',
      });
      expect(review.rating, 5);
    });
  });

  group('ThemeProvider persistence', () {
    test('persists and restores theme mode via rupaka_theme_mode_v1', () async {
      SharedPreferences.setMockInitialValues({});
      final provider = ThemeProvider();
      await provider.loadThemeMode();
      expect(provider.themeMode, ThemeMode.system);

      await provider.setThemeMode(ThemeMode.dark);
      expect(provider.isDarkMode, isTrue);

      final restored = ThemeProvider();
      await restored.loadThemeMode();
      expect(restored.themeMode, ThemeMode.dark);

      await restored.toggleTheme();
      expect(restored.themeMode, ThemeMode.light);
    });
  });
}
