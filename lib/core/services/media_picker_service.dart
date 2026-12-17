import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/app_constants.dart';

/// Hasil pemilihan file media yang sudah tervalidasi ekstensi dan ukuran.
class PickedMediaFile {
  const PickedMediaFile({
    required this.file,
    required this.fileName,
    required this.extension,
    required this.sizeBytes,
  });

  final File file;
  final String fileName;
  final String extension;
  final int sizeBytes;
}

/// Error validasi sebelum unggah media (ekstensi atau ukuran melebihi batas).
class MediaValidationException implements Exception {
  const MediaValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Layanan pemilih gambar (`image_picker`, <= 5 MB) & file asli (`file_picker`, <= 25 MB).
class MediaPickerService {
  MediaPickerService({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  Future<PickedMediaFile?> pickImage({
    required ImageSource source,
    int imageQuality = 90,
  }) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: imageQuality,
    );
    if (picked == null) return null;

    final file = File(picked.path);
    final sizeBytes = await file.length();
    final fileName = picked.name.isNotEmpty
        ? picked.name
        : _basename(picked.path);
    final ext = validateImageFile(fileName: fileName, sizeBytes: sizeBytes);

    return PickedMediaFile(
      file: file,
      fileName: fileName,
      extension: ext,
      sizeBytes: sizeBytes,
    );
  }

  Future<PickedMediaFile?> pickAssetFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: AppConstants.allowedAssetExtensions,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return null;

    final platformFile = result.files.single;
    final path = platformFile.path;
    if (path == null) {
      throw const MediaValidationException(
        'File tidak dapat dibaca dari penyimpanan perangkat.',
      );
    }

    final file = File(path);
    final sizeBytes =
        platformFile.size > 0 ? platformFile.size : await file.length();
    final fileName = platformFile.name.isNotEmpty
        ? platformFile.name
        : _basename(path);
    final ext = validateAssetFile(fileName: fileName, sizeBytes: sizeBytes);

    return PickedMediaFile(
      file: file,
      fileName: fileName,
      extension: ext,
      sizeBytes: sizeBytes,
    );
  }

  /// Validasi murni untuk gambar (avatar, QRIS, pratinjau, bukti transfer): JPG/PNG <= 5 MB.
  static String validateImageFile({
    required String fileName,
    required int sizeBytes,
  }) {
    final ext = _extractExtension(fileName);
    if (!AppConstants.allowedImageExtensions.contains(ext)) {
      throw const MediaValidationException(
        'Format gambar yang didukung: JPG atau PNG (maks. 5 MB).',
      );
    }
    if (sizeBytes <= 0 || sizeBytes > AppConstants.maxImageSizeBytes) {
      throw const MediaValidationException(
        'Ukuran gambar melebihi batas maksimal 5 MB.',
      );
    }
    return ext;
  }

  /// Validasi murni untuk file asli karya: PNG/JPG/PDF/ZIP <= 25 MB.
  static String validateAssetFile({
    required String fileName,
    required int sizeBytes,
  }) {
    final ext = _extractExtension(fileName);
    if (!AppConstants.allowedAssetExtensions.contains(ext)) {
      throw const MediaValidationException(
        'Format yang didukung: PNG, JPG, PDF, ZIP (maks. 25 MB).',
      );
    }
    if (sizeBytes <= 0 || sizeBytes > AppConstants.maxAssetFileSizeBytes) {
      throw const MediaValidationException(
        'Format yang didukung: PNG, JPG, PDF, ZIP (maks. 25 MB).',
      );
    }
    return ext;
  }

  static String _extractExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == fileName.length - 1) return '';
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  static String _basename(String path) {
    final parts = path.split(RegExp(r'[/\\]'));
    return parts.isNotEmpty ? parts.last : path;
  }
}
