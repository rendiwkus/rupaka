import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/media_picker_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../auth_profile/presentation/providers/auth_provider.dart';
import '../../data/draft_storage_service.dart';
import '../../data/publish_repository.dart';
import '../providers/publish_provider.dart';
import '../widgets/draft_banner.dart';
import '../widgets/license_selector.dart';
import 'my_artworks_screen.dart';

typedef PublishPreviewPicker = Future<PublishMediaFile?> Function(
  ImageSource source,
);
typedef PublishAssetPicker = Future<PublishMediaFile?> Function();

/// Layar Tab 2: Form publikasi karya baru (FR-12).
/// Mendukung unggah pratinjau (JPG/PNG <= 5 MB) & file asli (PNG/JPG/PDF/ZIP <= 25 MB)
/// berbasis `Uint8List` agar kompatibel di Android dan Flutter Web.
class PublishScreen extends StatefulWidget {
  const PublishScreen({
    super.key,
    this.publishProvider,
    this.previewPicker,
    this.assetPicker,
    this.locationService,
    this.draftStorageService,
  });

  final PublishProvider? publishProvider;
  final PublishPreviewPicker? previewPicker;
  final PublishAssetPicker? assetPicker;
  final LocationService? locationService;
  final DraftStorageService? draftStorageService;

  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  String? _lastUserId;

  @override
  Widget build(BuildContext context) {
    String? currentUserId;
    try {
      currentUserId = context.select<AuthProvider, String?>(
        (auth) => auth.currentUser?.id,
      );
    } on ProviderNotFoundException {
      currentUserId = null;
    }

    PublishProvider? existingProvider;
    if (widget.publishProvider == null) {
      try {
        existingProvider = Provider.of<PublishProvider>(context, listen: false);
      } on ProviderNotFoundException {
        existingProvider = null;
      }
    }

    final externalProvider = widget.publishProvider ?? existingProvider;
    if (_lastUserId != null &&
        _lastUserId != currentUserId &&
        externalProvider != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        externalProvider.clearState();
      });
    }
    _lastUserId = currentUserId;

    final body = _PublishScreenBody(
      key: ValueKey<String?>(currentUserId),
      previewPicker: widget.previewPicker,
      assetPicker: widget.assetPicker,
      locationService: widget.locationService,
      draftStorageService: widget.draftStorageService,
    );

    if (widget.publishProvider != null) {
      return ChangeNotifierProvider<PublishProvider>.value(
        value: widget.publishProvider!,
        child: body,
      );
    }

    if (existingProvider != null) {
      return body;
    }

    return ChangeNotifierProvider<PublishProvider>(
      key: ValueKey<String?>(currentUserId),
      create: (_) => PublishProvider(),
      child: body,
    );
  }
}

class _PublishScreenBody extends StatefulWidget {
  const _PublishScreenBody({
    super.key,
    this.previewPicker,
    this.assetPicker,
    this.locationService,
    this.draftStorageService,
  });

  final PublishPreviewPicker? previewPicker;
  final PublishAssetPicker? assetPicker;
  final LocationService? locationService;
  final DraftStorageService? draftStorageService;

  @override
  State<_PublishScreenBody> createState() => _PublishScreenBodyState();
}

class _PublishScreenBodyState extends State<_PublishScreenBody> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController(text: '0');
  final _cityController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  PublishMediaFile? _previewFile;
  PublishMediaFile? _assetFile;
  ArtworkCategory _category = ArtworkCategory.ilustrasi;
  LicenseType _licenseType = LicenseType.personal;
  double? _latitude;
  double? _longitude;
  bool _isDetectingLocation = false;
  bool _showMediaErrors = false;
  PublishDraft? _pendingDraft;
  Timer? _draftDebounce;
  bool _suppressDraftAutoSave = false;

  LocationService get _locationService =>
      widget.locationService ?? const LocationService();
  DraftStorageService get _draftStorage =>
      widget.draftStorageService ?? const DraftStorageService();

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_scheduleDraftSave);
    _descriptionController.addListener(_scheduleDraftSave);
    _priceController.addListener(_scheduleDraftSave);
    _cityController.addListener(_scheduleDraftSave);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkCreatorQris();
      _loadSavedDraft();
    });
  }

  @override
  void dispose() {
    _draftDebounce?.cancel();
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedDraft() async {
    final draft = await _draftStorage.loadDraft();
    if (!mounted || draft == null) return;
    setState(() => _pendingDraft = draft);
  }

  void _scheduleDraftSave() {
    if (_suppressDraftAutoSave || !mounted) return;
    _draftDebounce?.cancel();
    _draftDebounce = Timer(
      const Duration(milliseconds: 500),
      _persistCurrentDraft,
    );
  }

  Future<void> _persistCurrentDraft() async {
    if (!mounted || _suppressDraftAutoSave) return;
    final cityText = _cityController.text.trim();
    final parsedPrice = int.tryParse(_priceController.text.trim()) ?? 0;

    final draft = PublishDraft(
      title: _titleController.text,
      description: _descriptionController.text,
      category: _category.value,
      licenseType: _licenseType.value,
      price: _licenseType.isPaid ? parsedPrice : 0,
      city: cityText.isEmpty ? null : cityText,
      latitude: _latitude,
      longitude: _longitude,
      savedAt: DateTime.now(),
    );

    if (!draft.hasContent) {
      await _draftStorage.clearDraft();
      return;
    }

    await _draftStorage.saveDraft(draft);
  }

  Future<void> _restoreDraft() async {
    final draft = _pendingDraft;
    if (draft == null) return;

    _draftDebounce?.cancel();
    _suppressDraftAutoSave = true;
    try {
      final restoredLicense = draft.licenseEnum;
      _titleController.text = draft.title;
      _descriptionController.text = draft.description;
      _cityController.text = draft.city ?? '';
      _priceController.text = restoredLicense.isPaid
          ? (draft.price > 0 ? draft.price.toString() : '')
          : '0';

      setState(() {
        _category = draft.categoryEnum;
        _licenseType = restoredLicense;
        _latitude = draft.latitude;
        _longitude = draft.longitude;
        _pendingDraft = null;
      });
    } finally {
      _suppressDraftAutoSave = false;
    }

    if (draft.licenseEnum.isPaid && mounted) {
      final provider = context.read<PublishProvider>();
      if (provider.hasCreatorQris != true) {
        await _checkCreatorQris();
      }
    }

    if (!mounted) return;
    showRupakaSnackBar(
      context,
      message: 'Draf berhasil dipulihkan.',
      type: RupakaSnackBarType.success,
    );
  }

  Future<void> _discardDraft() async {
    _draftDebounce?.cancel();
    await _draftStorage.clearDraft();
    if (!mounted) return;
    setState(() => _pendingDraft = null);
    showRupakaSnackBar(
      context,
      message: 'Draf lokal dihapus.',
      type: RupakaSnackBarType.info,
    );
  }

  Future<bool> _checkCreatorQris() async {
    if (!mounted) return false;
    final userId = _readCurrentUserId();
    if (userId == null) return false;
    return context.read<PublishProvider>().checkCreatorQris(userId);
  }

  String? _readCurrentUserId() {
    try {
      final id = context.read<AuthProvider>().currentUser?.id;
      if (id == null || id.trim().isEmpty) return null;
      return id.trim();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _selectPreviewImage() async {
    if (context.read<PublishProvider>().isSubmitting) return;

    final source = await showRupakaSheet<ImageSource>(
      context: context,
      title: 'Pilih Gambar Pratinjau',
      builder: (sheetContext) {
        final colors = sheetContext.rupakaColors;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: colors.primary),
              title: const Text('Pilih dari Galeri'),
              subtitle: const Text('Format JPG atau PNG (maks. 5 MB)'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            Divider(color: colors.border),
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: colors.primary),
              title: const Text('Ambil dari Kamera'),
              subtitle: const Text('Ambil foto langsung dari perangkat'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        );
      },
    );

    if (source == null || !mounted) return;

    try {
      final file = widget.previewPicker != null
          ? await widget.previewPicker!(source)
          : await _pickPreviewBytes(source);
      if (file == null || !mounted) return;

      MediaPickerService.validateImageFile(
        fileName: file.fileName,
        sizeBytes: file.sizeBytes,
      );

      setState(() {
        _previewFile = file;
      });
    } on MediaValidationException catch (error) {
      if (!mounted) return;
      showRupakaSnackBar(
        context,
        message: error.message,
        type: RupakaSnackBarType.danger,
      );
    } catch (_) {
      if (!mounted) return;
      showRupakaSnackBar(
        context,
        message: 'Gagal memilih gambar pratinjau. Silakan coba lagi.',
        type: RupakaSnackBarType.danger,
      );
    }
  }

  Future<PublishMediaFile?> _pickPreviewBytes(ImageSource source) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 90,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    final fileName = picked.name.trim().isNotEmpty
        ? picked.name.trim()
        : _basename(picked.path);

    MediaPickerService.validateImageFile(
      fileName: fileName,
      sizeBytes: bytes.lengthInBytes,
    );

    return PublishMediaFile(bytes: bytes, fileName: fileName);
  }

  Future<void> _selectAssetFile() async {
    if (context.read<PublishProvider>().isSubmitting) return;

    try {
      final file = widget.assetPicker != null
          ? await widget.assetPicker!()
          : await _pickAssetBytes();
      if (file == null || !mounted) return;

      MediaPickerService.validateAssetFile(
        fileName: file.fileName,
        sizeBytes: file.sizeBytes,
      );

      setState(() {
        _assetFile = file;
      });
    } on MediaValidationException catch (error) {
      if (!mounted) return;
      showRupakaSnackBar(
        context,
        message: error.message,
        type: RupakaSnackBarType.danger,
      );
    } catch (_) {
      if (!mounted) return;
      showRupakaSnackBar(
        context,
        message: 'Gagal memilih file asli karya. Silakan coba lagi.',
        type: RupakaSnackBarType.danger,
      );
    }
  }

  Future<PublishMediaFile?> _pickAssetBytes() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: AppConstants.allowedAssetExtensions,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final platformFile = result.files.single;
    Uint8List? bytes = platformFile.bytes;
    if (bytes == null && platformFile.readStream != null) {
      final builder = BytesBuilder(copy: false);
      await for (final chunk in platformFile.readStream!) {
        builder.add(chunk);
        if (builder.length > AppConstants.maxAssetFileSizeBytes) {
          throw const MediaValidationException(
            'Format yang didukung: PNG, JPG, PDF, ZIP (maks. 25 MB).',
          );
        }
      }
      bytes = builder.takeBytes();
    }

    if (bytes == null) {
      throw const MediaValidationException(
        'File tidak dapat dibaca dari penyimpanan perangkat.',
      );
    }

    final fileName = platformFile.name.trim().isNotEmpty
        ? platformFile.name.trim()
        : (platformFile.path != null ? _basename(platformFile.path!) : 'karya');

    MediaPickerService.validateAssetFile(
      fileName: fileName,
      sizeBytes: bytes.lengthInBytes,
    );

    return PublishMediaFile(bytes: bytes, fileName: fileName);
  }

  void _onLicenseChanged(LicenseType next) {
    if (_licenseType == next) return;
    _suppressDraftAutoSave = true;
    try {
      setState(() {
        _licenseType = next;
        if (next == LicenseType.personal) {
          _priceController.text = '0';
        } else if (_priceController.text.trim() == '0') {
          _priceController.clear();
        }
      });
    } finally {
      _suppressDraftAutoSave = false;
    }
    _scheduleDraftSave();

    if (next.isPaid) {
      final provider = context.read<PublishProvider>();
      if (provider.hasCreatorQris != true) {
        _checkCreatorQris();
      }
    }
  }

  Future<void> _openQrisSetup() async {
    await Navigator.of(context).pushNamed(AppRoutes.qrisSetup);
    if (!mounted) return;
    await _checkCreatorQris();
  }

  Future<void> _detectLocation() async {
    if (_isDetectingLocation || context.read<PublishProvider>().isSubmitting) {
      return;
    }

    setState(() => _isDetectingLocation = true);
    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
      _scheduleDraftSave();
      showRupakaSnackBar(
        context,
        message: 'Koordinat lokasi GPS berhasil dideteksi.',
        type: RupakaSnackBarType.success,
      );
    } on LocationException catch (error) {
      if (!mounted) return;
      showRupakaSnackBar(
        context,
        message:
            '${error.message} Anda tetap dapat mengetik nama kota secara manual.',
        type: RupakaSnackBarType.warning,
        actionLabel: (error.isPermanentlyDenied || error.isServiceDisabled)
            ? 'Pengaturan'
            : null,
        onAction: error.isPermanentlyDenied
            ? () => _locationService.openAppSettings()
            : (error.isServiceDisabled
                ? () => _locationService.openLocationSettings()
                : null),
      );
    } catch (_) {
      if (!mounted) return;
      showRupakaSnackBar(
        context,
        message:
            'Lokasi GPS belum dapat dideteksi. Anda tetap dapat mengetik kota secara manual.',
        type: RupakaSnackBarType.warning,
      );
    } finally {
      if (mounted) {
        setState(() => _isDetectingLocation = false);
      }
    }
  }

  void _clearDetectedCoordinates() {
    setState(() {
      _latitude = null;
      _longitude = null;
    });
    _scheduleDraftSave();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _showMediaErrors = true);

    final isFormValid = _formKey.currentState?.validate() ?? false;
    final preview = _previewFile;
    final asset = _assetFile;

    if (!isFormValid || preview == null || asset == null) {
      showRupakaSnackBar(
        context,
        message: 'Lengkapi pratinjau, file asli, dan seluruh kolom wajib.',
        type: RupakaSnackBarType.warning,
      );
      return;
    }

    final creatorId = _readCurrentUserId();
    if (creatorId == null) {
      showRupakaSnackBar(
        context,
        message: 'Sesi kreator tidak ditemukan. Silakan masuk kembali.',
        type: RupakaSnackBarType.danger,
      );
      return;
    }

    final provider = context.read<PublishProvider>();
    if (_licenseType.isPaid) {
      final hasQris =
          provider.hasCreatorQris ?? await provider.checkCreatorQris(creatorId);
      if (!mounted) return;
      if (!hasQris) {
        showRupakaSnackBar(
          context,
          message: 'Pasang QRIS kreator terlebih dahulu untuk karya berbayar.',
          type: RupakaSnackBarType.warning,
          actionLabel: 'Atur QRIS',
          onAction: _openQrisSetup,
        );
        return;
      }
    }

    final price =
        _licenseType.isPaid ? int.parse(_priceController.text.trim()) : 0;
    final cityText = _cityController.text.trim();

    final created = await provider.publishArtwork(
      creatorId: creatorId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      licenseType: _licenseType,
      price: price,
      preview: preview,
      asset: asset,
      city: cityText.isEmpty ? null : cityText,
      latitude: _latitude,
      longitude: _longitude,
    );

    if (!mounted) return;

    if (created != null) {
      _draftDebounce?.cancel();
      await _draftStorage.clearDraft();
      if (!mounted) return;
      showRupakaSnackBar(
        context,
        message: 'Karya "${created.title}" berhasil dipublikasikan.',
        type: RupakaSnackBarType.success,
      );
      _resetForm();
    } else if (provider.errorMessage != null) {
      showRupakaSnackBar(
        context,
        message: provider.errorMessage!,
        type: RupakaSnackBarType.danger,
      );
    }
  }

  void _resetForm() {
    _draftDebounce?.cancel();
    _suppressDraftAutoSave = true;
    try {
      _formKey.currentState?.reset();
      _titleController.clear();
      _descriptionController.clear();
      _priceController.text = '0';
      _cityController.clear();
      setState(() {
        _previewFile = null;
        _assetFile = null;
        _category = ArtworkCategory.ilustrasi;
        _licenseType = LicenseType.personal;
        _latitude = null;
        _longitude = null;
        _pendingDraft = null;
        _showMediaErrors = false;
      });
    } finally {
      _suppressDraftAutoSave = false;
    }
    context.read<PublishProvider>().resetProgress();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final publishProvider = context.watch<PublishProvider>();
    final isSubmitting = publishProvider.isSubmitting;
    final showQrisWarning =
        _licenseType.isPaid && publishProvider.hasCreatorQris == false;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Publikasikan Karya'),
        actions: [
          TextButton.icon(
            key: const Key('open-my-artworks-button'),
            onPressed: isSubmitting
                ? null
                : () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const MyArtworksScreen(),
                      ),
                    ),
            icon: const Icon(Icons.collections_bookmark_outlined, size: 18),
            label: const Text('Karyaku'),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              if (_pendingDraft != null) ...[
                DraftBanner(
                  draft: _pendingDraft!,
                  enabled: !isSubmitting,
                  onRestore: _restoreDraft,
                  onDiscard: _discardDraft,
                ),
                const SizedBox(height: 16),
              ],

              // 1. Pratinjau Gambar (image_picker -> Galeri / Kamera)
              Text('Pratinjau Karya', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Format JPG atau PNG (maks. 5 MB). Tampil di galeri Explore.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              _PreviewPickerBox(
                file: _previewFile,
                hasError: _showMediaErrors && _previewFile == null,
                enabled: !isSubmitting,
                onPick: _selectPreviewImage,
                onInspect: _previewFile == null
                    ? null
                    : () => showRupakaImageLightbox(
                          context: context,
                          imageProvider: MemoryImage(_previewFile!.bytes),
                          caption: _previewFile!.fileName,
                        ),
              ),
              if (_showMediaErrors && _previewFile == null) ...[
                const SizedBox(height: 6),
                Text(
                  'Gambar pratinjau karya wajib dipilih.',
                  style: textTheme.bodySmall?.copyWith(color: colors.danger),
                ),
              ],
              const SizedBox(height: 20),

              // 2. File Asli Karya (PNG/JPG/PDF/ZIP <= 25 MB)
              Text('File Asli Karya', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Format PNG, JPG, PDF, atau ZIP (maks. 25 MB). Terkunci aman hingga pembeli disetujui.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              _AssetPickerTile(
                file: _assetFile,
                hasError: _showMediaErrors && _assetFile == null,
                enabled: !isSubmitting,
                onTap: _selectAssetFile,
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Karya vektor (.AI, .EPS, .SVG, .CDR) atau paket preset wajib dikemas dalam .ZIP atau diekspor sebagai Vector .PDF (maks. 25 MB).',
                      key: const Key('vector-artwork-helper-text'),
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              if (_showMediaErrors && _assetFile == null) ...[
                const SizedBox(height: 6),
                Text(
                  'File asli karya wajib dipilih.',
                  style: textTheme.bodySmall?.copyWith(color: colors.danger),
                ),
              ],
              const SizedBox(height: 20),

              // 3. Metadata Karya: Judul, Deskripsi, Kategori
              Text('Detail Karya', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              Text(
                'Judul Karya',
                style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleController,
                enabled: !isSubmitting,
                maxLength: 100,
                textInputAction: TextInputAction.next,
                style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Contoh: Ilustrasi Flora Nusantara — Paket Vektor',
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Judul karya wajib diisi.';
                  if (text.length < 3) return 'Judul karya minimal 3 karakter.';
                  if (text.length > 100) {
                    return 'Judul karya maksimal 100 karakter.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              Text(
                'Deskripsi Karya',
                style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descriptionController,
                enabled: !isSubmitting,
                maxLength: PublishRepository.maxDescriptionLength,
                minLines: 3,
                maxLines: 5,
                style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
                decoration: const InputDecoration(
                  hintText:
                      'Jelaskan detail berkas, resolusi, dan cakupan karya (minimal 10 karakter)',
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Deskripsi karya wajib diisi.';
                  if (text.length < 10) {
                    return 'Deskripsi karya minimal 10 karakter.';
                  }
                  if (text.length > PublishRepository.maxDescriptionLength) {
                    return 'Deskripsi karya maksimal 5.000 karakter.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              Text(
                'Kategori',
                style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ArtworkCategory.values.map((category) {
                  final selected = category == _category;
                  return ChoiceChip(
                    label: Text(category.label),
                    selected: selected,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: isSubmitting
                        ? null
                        : (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _category = category);
                            _scheduleDraftSave();
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),

              // 4. Pilihan Lisensi & Harga
              Text('Lisensi & Harga', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Pilih hak guna yang jelas agar pembeli memahami batas pemakaian.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              LicenseSelector(
                selectedLicense: _licenseType,
                enabled: !isSubmitting,
                onChanged: _onLicenseChanged,
              ),
              const SizedBox(height: 16),

              Text(
                'Harga Lisensi (Rupiah)',
                style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const Key('publish-price-field'),
                controller: _priceController,
                enabled: !isSubmitting && _licenseType.isPaid,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: AppTheme.monoStyle(
                  context,
                  fontSize: 16,
                  color: _licenseType.isPaid
                      ? colors.textPrimary
                      : colors.textSecondary,
                ),
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  prefixStyle: AppTheme.monoStyle(
                    context,
                    fontSize: 16,
                    color: _licenseType.isPaid
                        ? colors.textPrimary
                        : colors.textSecondary,
                  ),
                  hintText: _licenseType.isPaid ? 'Minimal 1000' : '0',
                  helperText: _licenseType.isPaid
                      ? 'Minimal Rp 1.000 untuk lisensi ${_licenseType.shortLabel}.'
                      : 'Otomatis Rp 0 dan terkunci untuk lisensi Personal (Gratis).',
                ),
                validator: (value) {
                  if (!_licenseType.isPaid) return null;
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) {
                    return 'Harga karya berbayar wajib diisi.';
                  }
                  final parsed = int.tryParse(raw);
                  if (parsed == null) {
                    return 'Masukkan nominal angka bulat yang valid.';
                  }
                  if (parsed < AppConstants.minPaidArtworkPrice) {
                    return 'Harga minimal Rp 1.000 untuk lisensi ${_licenseType.shortLabel}.';
                  }
                  if (parsed > PublishRepository.maxArtworkPrice) {
                    return 'Harga karya maksimal Rp 100.000.000.';
                  }
                  return null;
                },
              ),

              if (showQrisWarning) ...[
                const SizedBox(height: 14),
                _QrisWarningBanner(
                  enabled: !isSubmitting,
                  onSetupPressed: _openQrisSetup,
                ),
              ],
              const SizedBox(height: 22),

              // 5. Lokasi Kreator (Opsional, untuk fitur "Kreator Terdekat")
              Text('Lokasi Kreator (Opsional)', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Membantu pembeli menemukan karya Anda pada fitur Kreator Terdekat.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Kota / Daerah',
                style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const Key('publish-city-field'),
                controller: _cityController,
                enabled: !isSubmitting,
                textInputAction: TextInputAction.done,
                style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Contoh: Singaraja, Denpasar, Bandung',
                  prefixIcon: Icon(Icons.location_city_outlined),
                ),
              ),
              const SizedBox(height: 10),
              RupakaButton(
                key: const Key('detect-gps-button'),
                label: 'Deteksi Lokasi GPS',
                icon: Icons.my_location_rounded,
                variant: RupakaButtonVariant.secondary,
                isLoading: _isDetectingLocation,
                onPressed: isSubmitting ? null : _detectLocation,
              ),
              if (_latitude != null && _longitude != null) ...[
                const SizedBox(height: 10),
                _LocationStatusChip(
                  latitude: _latitude!,
                  longitude: _longitude!,
                  enabled: !isSubmitting,
                  onClear: _clearDetectedCoordinates,
                ),
              ],
              const SizedBox(height: 24),

              // 6. Progress 3 Tahap & Tombol Publikasikan
              if (isSubmitting) ...[
                _PublishProgressCard(
                  progress: publishProvider.uploadProgress,
                  stepLabel:
                      publishProvider.uploadStepLabel ?? 'Memulai unggahan...',
                ),
                const SizedBox(height: 14),
              ],
              RupakaButton(
                label: 'Publikasikan Karya',
                icon: Icons.cloud_upload_outlined,
                isLoading: isSubmitting,
                onPressed: isSubmitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _basename(String path) {
    final parts = path.split(RegExp(r'[/\\]'));
    return parts.isNotEmpty ? parts.last : path;
  }
}

class _PreviewPickerBox extends StatelessWidget {
  const _PreviewPickerBox({
    required this.file,
    required this.hasError,
    required this.enabled,
    required this.onPick,
    required this.onInspect,
  });

  final PublishMediaFile? file;
  final bool hasError;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback? onInspect;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final borderColor = hasError ? colors.danger : colors.border;

    if (file == null) {
      return Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('pick-preview-area'),
          onTap: enabled ? onPick : null,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 164),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(
                    Icons.add_photo_alternate_outlined,
                    color: colors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Pilih Gambar Pratinjau',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Ketuk untuk memilih dari Galeri atau Kamera',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: onInspect,
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.memory(
                file!.bytes,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 40,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Divider(color: colors.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            child: Row(
              children: [
                Icon(Icons.image_outlined, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file!.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      Text(
                        RupakaFormatters.formatFileSize(file!.sizeBytes),
                        style: AppTheme.monoStyle(
                          context,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: enabled ? onPick : null,
                  child: const Text('Ganti'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AssetPickerTile extends StatelessWidget {
  const _AssetPickerTile({
    required this.file,
    required this.hasError,
    required this.enabled,
    required this.onTap,
  });

  final PublishMediaFile? file;
  final bool hasError;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final borderColor = hasError ? colors.danger : colors.border;

    final ext = _extractExt(file?.fileName ?? '');
    final iconData = switch (ext) {
      'pdf' => Icons.picture_as_pdf_outlined,
      'zip' => Icons.folder_zip_outlined,
      'png' || 'jpg' || 'jpeg' => Icons.image_outlined,
      _ => Icons.upload_file_outlined,
    };

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('pick-asset-area'),
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (file != null ? colors.primary : colors.surfaceVariant)
                        .withValues(alpha: file != null ? 0.12 : 1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(
                    iconData,
                    color: file != null ? colors.primary : colors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: file == null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilih File Asli Karya',
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'PNG, JPG, PDF, atau ZIP (maks. 25 MB)',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              file!.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${ext.toUpperCase()} • ${RupakaFormatters.formatFileSize(file!.sizeBytes)}',
                              style: AppTheme.monoStyle(
                                context,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(width: 8),
                Text(
                  file == null ? 'Pilih' : 'Ganti',
                  style: textTheme.labelLarge?.copyWith(color: colors.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _extractExt(String fileName) {
    final idx = fileName.lastIndexOf('.');
    if (idx < 0 || idx == fileName.length - 1) return '';
    return fileName.substring(idx + 1).toLowerCase();
  }
}

class _QrisWarningBanner extends StatelessWidget {
  const _QrisWarningBanner({
    required this.enabled,
    required this.onSetupPressed,
  });

  final bool enabled;
  final VoidCallback onSetupPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      key: const Key('qris-warning-banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: colors.warning,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'QRIS Kreator Belum Terpasang',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pasang QRIS di profil Anda agar pembeli dapat membayar karya Komersial atau Eksklusif.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RupakaButton(
            label: 'Atur QRIS Sekarang',
            icon: Icons.qr_code_2_rounded,
            variant: RupakaButtonVariant.outlined,
            isFullWidth: false,
            onPressed: enabled ? onSetupPressed : null,
          ),
        ],
      ),
    );
  }
}

class _PublishProgressCard extends StatelessWidget {
  const _PublishProgressCard({
    required this.progress,
    required this.stepLabel,
  });

  final double progress;
  final String stepLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final clamped = progress.clamp(0.0, 1.0);
    final percent = (clamped * 100).round();

    return Container(
      key: const Key('publish-progress-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  stepLabel,
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: AppTheme.monoStyle(
                  context,
                  fontSize: 13,
                  color: colors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: clamped > 0 ? clamped : null,
              minHeight: 8,
              backgroundColor: colors.surfaceVariant,
              color: colors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationStatusChip extends StatelessWidget {
  const _LocationStatusChip({
    required this.latitude,
    required this.longitude,
    required this.enabled,
    required this.onClear,
  });

  final double latitude;
  final double longitude;
  final bool enabled;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      key: const Key('gps-coordinates-status'),
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: colors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: colors.success.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.gps_fixed_rounded, size: 18, color: colors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Koordinat GPS terdeteksi',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}',
                  style: AppTheme.monoStyle(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.success,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hapus koordinat GPS',
            constraints: const BoxConstraints(
              minWidth: AppTheme.minTouchTarget,
              minHeight: AppTheme.minTouchTarget,
            ),
            onPressed: enabled ? onClear : null,
            icon: Icon(Icons.close_rounded, size: 18, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
