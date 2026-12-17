/// Model file asli karya terproteksi RLS sesuai tabel `public.artwork_assets`.
class ArtworkAssetModel {
  const ArtworkAssetModel({
    required this.id,
    required this.artworkId,
    required this.fileUrl,
    required this.fileName,
    required this.fileSizeBytes,
    this.createdAt,
  });

  final String id;
  final String artworkId;
  final String fileUrl;
  final String fileName;
  final int fileSizeBytes;
  final DateTime? createdAt;

  factory ArtworkAssetModel.fromJson(Map<String, dynamic> json) {
    return ArtworkAssetModel(
      id: (json['id'] ?? '').toString(),
      artworkId: (json['artwork_id'] ?? '').toString(),
      fileUrl: (json['file_url'] ?? '').toString(),
      fileName: (json['file_name'] ?? '').toString(),
      fileSizeBytes: (json['file_size_bytes'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'artwork_id': artworkId,
      'file_url': fileUrl,
      'file_name': fileName,
      'file_size_bytes': fileSizeBytes,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }

  ArtworkAssetModel copyWith({
    String? id,
    String? artworkId,
    String? fileUrl,
    String? fileName,
    int? fileSizeBytes,
    DateTime? createdAt,
  }) {
    return ArtworkAssetModel(
      id: id ?? this.id,
      artworkId: artworkId ?? this.artworkId,
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
