import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/media_picker_service.dart';
import '../../../models/profile_model.dart';

/// Repository profil pengguna & unggah media (avatar & QRIS) ke bucket privat `rupaka-media`.
/// Seluruh pemanggilan Supabase untuk profil diisolasi di kelas ini.
class ProfileRepository {
  const ProfileRepository();

  Future<ProfileModel?> fetchProfile(String userId) async {
    final row = await SupabaseConfig.client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (row == null) return null;
    final profile = ProfileModel.fromJson(row);
    return _attachSignedUrls(profile);
  }

  Future<ProfileModel> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String bio,
    String? city,
  }) async {
    final normalizedUsername = username
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
    final trimmedCity = city?.trim();

    final row = await SupabaseConfig.client
        .from('profiles')
        .update({
          'full_name': fullName.trim(),
          'username': normalizedUsername,
          'bio': bio.trim(),
          'city': (trimmedCity == null || trimmedCity.isEmpty)
              ? null
              : trimmedCity,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', userId)
        .select()
        .single();

    return _attachSignedUrls(ProfileModel.fromJson(row));
  }

  Future<ProfileModel> uploadAvatar({
    required String userId,
    required PickedMediaFile media,
  }) async {
    MediaPickerService.validateImageFile(
      fileName: media.fileName,
      sizeBytes: media.sizeBytes,
    );

    final storagePath =
        '${AppConstants.avatarsFolder}/$userId/avatar.${media.extension}';
    await SupabaseConfig.client.storage
        .from(AppConstants.storageBucket)
        .upload(
          storagePath,
          media.file,
          fileOptions: FileOptions(
            upsert: true,
            contentType: _mimeTypeForImage(media.extension),
          ),
        );

    final row = await SupabaseConfig.client
        .from('profiles')
        .update({
          'avatar_url': storagePath,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', userId)
        .select()
        .single();

    return _attachSignedUrls(ProfileModel.fromJson(row));
  }

  Future<ProfileModel> uploadQris({
    required String userId,
    required PickedMediaFile media,
  }) async {
    MediaPickerService.validateImageFile(
      fileName: media.fileName,
      sizeBytes: media.sizeBytes,
    );

    final storagePath =
        '${AppConstants.qrisFolder}/$userId/qris.${media.extension}';
    await SupabaseConfig.client.storage
        .from(AppConstants.storageBucket)
        .upload(
          storagePath,
          media.file,
          fileOptions: FileOptions(
            upsert: true,
            contentType: _mimeTypeForImage(media.extension),
          ),
        );

    final row = await SupabaseConfig.client
        .from('profiles')
        .update({
          'qris_image_url': storagePath,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', userId)
        .select()
        .single();

    return _attachSignedUrls(ProfileModel.fromJson(row));
  }

  /// Membuat Signed URL untuk path relatif di `rupaka-media`, atau langsung
  /// mengembalikan URL eksternal (misal foto avatar bawaan OAuth Google/Facebook).
  Future<String?> createSignedMediaUrl(
    String? storagePath, {
    required int expiresInSeconds,
  }) async {
    final trimmed = storagePath?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    try {
      return await SupabaseConfig.client.storage
          .from(AppConstants.storageBucket)
          .createSignedUrl(trimmed, expiresInSeconds);
    } catch (_) {
      return null;
    }
  }

  Future<ProfileModel> _attachSignedUrls(ProfileModel profile) async {
    final results = await Future.wait<String?>([
      createSignedMediaUrl(
        profile.avatarUrl,
        expiresInSeconds: AppConstants.avatarSignedUrlSeconds,
      ),
      createSignedMediaUrl(
        profile.qrisImageUrl,
        expiresInSeconds: AppConstants.qrisSignedUrlSeconds,
      ),
    ]);

    return profile.copyWith(
      avatarSignedUrl: results[0],
      qrisSignedUrl: results[1],
    );
  }

  String _mimeTypeForImage(String ext) {
    return switch (ext.toLowerCase()) {
      'png' => 'image/png',
      _ => 'image/jpeg',
    };
  }

  /// Pemetaan error database/storage/jaringan menjadi pesan Bahasa Indonesia ramah.
  String mapErrorMessage(Object error) {
    if (error is MediaValidationException) {
      return error.message;
    }
    if (error is PostgrestException) {
      if (error.code == '23505') {
        return 'Username ini sudah digunakan pengguna lain. Silakan pilih username lain.';
      }
      return 'Gagal menyimpan perubahan profil. Silakan coba lagi.';
    }
    if (error is StorageException) {
      return 'Gagal mengunggah gambar ke server. Pastikan ukuran gambar maksimal 5 MB.';
    }
    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('clientexception')) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
    }
    return 'Terjadi kendala saat memproses profil. Silakan coba beberapa saat lagi.';
  }
}
