import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/license_badge.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/rupaka_state_views.dart';
import '../../../../models/artwork_model.dart';
import '../../../auth_profile/presentation/providers/auth_provider.dart';
import '../../data/publish_repository.dart';
import '../providers/my_artworks_provider.dart';

/// Halaman "Karyaku" (FR-15): daftar karya milik kreator login dengan status
/// `Active`, `Sold Out`, dan `Archived`, serta aksi Edit metadata dan Arsipkan/Aktifkan.
class MyArtworksScreen extends StatefulWidget {
  const MyArtworksScreen({
    super.key,
    this.myArtworksProvider,
    this.onUploadFirstPressed,
  });

  final MyArtworksProvider? myArtworksProvider;
  final VoidCallback? onUploadFirstPressed;

  @override
  State<MyArtworksScreen> createState() => _MyArtworksScreenState();
}

class _MyArtworksScreenState extends State<MyArtworksScreen> {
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

    MyArtworksProvider? existing;
    if (widget.myArtworksProvider == null) {
      try {
        existing = Provider.of<MyArtworksProvider>(context, listen: false);
      } on ProviderNotFoundException {
        existing = null;
      }
    }

    final externalProvider = widget.myArtworksProvider ?? existing;
    if (_lastUserId != null &&
        _lastUserId != currentUserId &&
        externalProvider != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        externalProvider.clearState();
      });
    }
    _lastUserId = currentUserId;

    final body = _MyArtworksBody(
      key: ValueKey<String?>(currentUserId),
      onUploadFirstPressed: widget.onUploadFirstPressed,
    );

    if (widget.myArtworksProvider != null) {
      return ChangeNotifierProvider<MyArtworksProvider>.value(
        value: widget.myArtworksProvider!,
        child: body,
      );
    }

    if (existing != null) {
      return body;
    }

    return ChangeNotifierProvider<MyArtworksProvider>(
      key: ValueKey<String?>(currentUserId),
      create: (_) => MyArtworksProvider(),
      child: body,
    );
  }
}

class _MyArtworksBody extends StatefulWidget {
  const _MyArtworksBody({super.key, this.onUploadFirstPressed});

  final VoidCallback? onUploadFirstPressed;

  @override
  State<_MyArtworksBody> createState() => _MyArtworksBodyState();
}

class _MyArtworksBodyState extends State<_MyArtworksBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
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

  Future<void> _loadInitial() async {
    if (!mounted) return;
    final creatorId = _readCurrentUserId();
    if (creatorId == null) return;
    await context.read<MyArtworksProvider>().loadMyArtworks(creatorId);
  }

  Future<void> _reload() async {
    final creatorId = _readCurrentUserId();
    if (creatorId == null) return;
    await context.read<MyArtworksProvider>().loadMyArtworks(creatorId);
  }

  void _handleUploadFirst() {
    if (widget.onUploadFirstPressed != null) {
      widget.onUploadFirstPressed!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _openEditSheet(ArtworkModel artwork) async {
    final provider = context.read<MyArtworksProvider>();
    final updated = await showRupakaSheet<ArtworkModel>(
      context: context,
      title: 'Edit Metadata Karya',
      builder: (sheetContext) => _EditArtworkSheetBody(
        artwork: artwork,
        onSave: (title, description, price) {
          return provider.updateMetadata(
            artwork: artwork,
            title: title,
            description: description,
            price: price,
          );
        },
        getErrorMessage: () => provider.actionErrorMessage,
      ),
    );

    if (!mounted || updated == null) return;
    showRupakaSnackBar(
      context,
      message: 'Karya "${updated.title}" berhasil diperbarui.',
      type: RupakaSnackBarType.success,
    );
  }

  Future<void> _confirmToggleArchive(ArtworkModel artwork) async {
    if (artwork.isSoldOut) return;

    final isArchiving = !artwork.isArchived;
    final confirmed = await showRupakaDialog(
      context: context,
      title: isArchiving ? 'Arsipkan Karya?' : 'Aktifkan Kembali Karya?',
      message: isArchiving
          ? 'Karya "${artwork.title}" akan disembunyikan dari katalog Explore hingga Anda mengaktifkannya lagi.'
          : 'Karya "${artwork.title}" akan tampil kembali di katalog Explore.',
      confirmLabel: isArchiving ? 'Arsipkan' : 'Aktifkan',
      isDestructive: isArchiving,
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<MyArtworksProvider>();
    final updated = await provider.toggleArchiveStatus(artwork);
    if (!mounted) return;

    if (updated != null) {
      showRupakaSnackBar(
        context,
        message: updated.isArchived
            ? 'Karya "${updated.title}" diarsipkan.'
            : 'Karya "${updated.title}" diaktifkan kembali.',
        type: RupakaSnackBarType.success,
      );
    } else if (provider.actionErrorMessage != null) {
      showRupakaSnackBar(
        context,
        message: provider.actionErrorMessage!,
        type: RupakaSnackBarType.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final provider = context.watch<MyArtworksProvider>();
    final artworks = provider.artworks;

    Widget body;
    if (provider.isLoading && artworks.isEmpty) {
      body = const SingleChildScrollView(
        child: OrderListSkeleton(itemCount: 4),
      );
    } else if (provider.errorMessage != null && artworks.isEmpty) {
      body = RupakaErrorView(
        message: provider.errorMessage!,
        onRetry: _reload,
      );
    } else if (artworks.isEmpty) {
      body = RupakaEmptyState(
        icon: Icons.collections_bookmark_outlined,
        title: 'Belum Ada Karya',
        description:
            'Karya yang Anda unggah akan tampil di sini untuk dipantau, diedit, atau diarsipkan.',
        actionLabel: 'Unggah Karya Pertama',
        onAction: _handleUploadFirst,
      );
    } else {
      body = RefreshIndicator(
        color: colors.primary,
        onRefresh: _reload,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          itemCount: artworks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final artwork = artworks[index];
            return _MyArtworkCard(
              artwork: artwork,
              isBusy: provider.isUpdating,
              onEdit: () => _openEditSheet(artwork),
              onToggleArchive: () => _confirmToggleArchive(artwork),
            );
          },
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Karyaku'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang daftar karya',
            constraints: const BoxConstraints(
              minWidth: AppTheme.minTouchTarget,
              minHeight: AppTheme.minTouchTarget,
            ),
            onPressed: provider.isLoading ? null : _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(child: body),
    );
  }
}

class _MyArtworkCard extends StatelessWidget {
  const _MyArtworkCard({
    required this.artwork,
    required this.isBusy,
    required this.onEdit,
    required this.onToggleArchive,
  });

  final ArtworkModel artwork;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onToggleArchive;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final cityText = artwork.city?.trim();
    final metaLine = (cityText != null && cityText.isNotEmpty)
        ? '${artwork.categoryEnum.label} • $cityText'
        : artwork.categoryEnum.label;

    return Container(
      key: Key('my-artwork-card-${artwork.id}'),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ArtworkThumbnail(signedUrl: artwork.previewSignedUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              artwork.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _ArtworkStatusBadge(status: artwork.statusEnum),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        metaLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LicenseBadge.fromCode(artwork.licenseType),
                          Text(
                            RupakaFormatters.formatRupiah(
                              artwork.price,
                              zeroAsFree: true,
                            ),
                            style: AppTheme.monoStyle(
                              context,
                              fontSize: 13,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: colors.border),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: RupakaButton(
                    key: Key('edit-artwork-${artwork.id}'),
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    variant: RupakaButtonVariant.outlined,
                    onPressed: isBusy ? null : onEdit,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RupakaButton(
                    key: Key('archive-artwork-${artwork.id}'),
                    label: artwork.isArchived ? 'Aktifkan' : 'Arsipkan',
                    icon: artwork.isArchived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                    variant: artwork.isArchived
                        ? RupakaButtonVariant.secondary
                        : RupakaButtonVariant.outlined,
                    onPressed: (isBusy || artwork.isSoldOut)
                        ? null
                        : onToggleArchive,
                  ),
                ),
              ],
            ),
            if (artwork.isSoldOut) ...[
              const SizedBox(height: 8),
              Text(
                'Karya sudah Sold Out — harga dan status arsip terkunci permanen.',
                style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ArtworkThumbnail extends StatelessWidget {
  const _ArtworkThumbnail({required this.signedUrl});

  final String? signedUrl;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final url = signedUrl?.trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusChip),
      child: SizedBox(
        width: 72,
        height: 72,
        child: (url != null && url.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(color: colors.surfaceVariant),
                errorWidget: (_, _, _) => const _ThumbnailFallback(),
              )
            : const _ThumbnailFallback(),
      ),
    );
  }
}

class _ThumbnailFallback extends StatelessWidget {
  const _ThumbnailFallback();

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        border: Border.all(color: colors.border),
      ),
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 24,
          color: colors.textSecondary,
        ),
      ),
    );
  }
}

class _ArtworkStatusBadge extends StatelessWidget {
  const _ArtworkStatusBadge({required this.status});

  final ArtworkStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final (Color accent, IconData icon) = switch (status) {
      ArtworkStatus.active => (colors.success, Icons.check_circle_outline),
      ArtworkStatus.soldOut => (colors.danger, Icons.sell_outlined),
      ArtworkStatus.archived => (colors.warning, Icons.inventory_2_outlined),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: accent),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditArtworkSheetBody extends StatefulWidget {
  const _EditArtworkSheetBody({
    required this.artwork,
    required this.onSave,
    required this.getErrorMessage,
  });

  final ArtworkModel artwork;
  final Future<ArtworkModel?> Function(
    String title,
    String description,
    int price,
  ) onSave;
  final String? Function() getErrorMessage;

  @override
  State<_EditArtworkSheetBody> createState() => _EditArtworkSheetBodyState();
}

class _EditArtworkSheetBodyState extends State<_EditArtworkSheetBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  bool _isSaving = false;
  String? _inlineError;

  bool get _canEditPrice =>
      !widget.artwork.isSoldOut && widget.artwork.licenseEnum.isPaid;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.artwork.title);
    _descriptionController =
        TextEditingController(text: widget.artwork.description);
    _priceController =
        TextEditingController(text: widget.artwork.price.toString());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = _canEditPrice
        ? int.parse(_priceController.text.trim())
        : widget.artwork.price;

    setState(() {
      _isSaving = true;
      _inlineError = null;
    });

    final updated = await widget.onSave(
      _titleController.text.trim(),
      _descriptionController.text.trim(),
      price,
    );

    if (!mounted) return;
    if (updated != null) {
      Navigator.of(context).pop(updated);
      return;
    }

    setState(() {
      _isSaving = false;
      _inlineError = widget.getErrorMessage() ??
          'Gagal memperbarui karya. Silakan coba lagi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final priceHelper = widget.artwork.isSoldOut
        ? 'Harga tidak dapat diubah karena karya berstatus Sold Out.'
        : (widget.artwork.licenseEnum.isPaid
            ? 'Minimal Rp 1.000 untuk lisensi ${widget.artwork.licenseEnum.shortLabel}.'
            : 'Harga terkunci Rp 0 untuk lisensi Personal (Gratis).');

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Judul Karya',
              style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('edit-artwork-title-field'),
              controller: _titleController,
              enabled: !_isSaving,
              maxLength: 100,
              style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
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
            const SizedBox(height: 12),
            Text(
              'Deskripsi Karya',
              style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('edit-artwork-description-field'),
              controller: _descriptionController,
              enabled: !_isSaving,
              maxLength: PublishRepository.maxDescriptionLength,
              minLines: 3,
              maxLines: 5,
              style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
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
            const SizedBox(height: 12),
            Text(
              'Harga Lisensi (Rupiah)',
              style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('edit-artwork-price-field'),
              controller: _priceController,
              enabled: !_isSaving && _canEditPrice,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: AppTheme.monoStyle(
                context,
                fontSize: 16,
                color: _canEditPrice ? colors.textPrimary : colors.textSecondary,
              ),
              decoration: InputDecoration(
                prefixText: 'Rp ',
                prefixStyle: AppTheme.monoStyle(
                  context,
                  fontSize: 16,
                  color:
                      _canEditPrice ? colors.textPrimary : colors.textSecondary,
                ),
                helperText: priceHelper,
                helperMaxLines: 2,
              ),
              validator: (value) {
                if (!_canEditPrice) return null;
                final raw = value?.trim() ?? '';
                if (raw.isEmpty) return 'Harga karya berbayar wajib diisi.';
                final parsed = int.tryParse(raw);
                if (parsed == null) {
                  return 'Masukkan nominal angka bulat yang valid.';
                }
                if (parsed < AppConstants.minPaidArtworkPrice) {
                  return 'Harga minimal Rp 1.000 untuk lisensi ${widget.artwork.licenseEnum.shortLabel}.';
                }
                if (parsed > PublishRepository.maxArtworkPrice) {
                  return 'Harga karya maksimal Rp 100.000.000.';
                }
                return null;
              },
            ),
            if (_inlineError != null) ...[
              const SizedBox(height: 12),
              Text(
                _inlineError!,
                style: textTheme.bodySmall?.copyWith(color: colors.danger),
              ),
            ],
            const SizedBox(height: 18),
            RupakaButton(
              key: const Key('save-artwork-edit-button'),
              label: 'Simpan Perubahan',
              icon: Icons.check_rounded,
              isLoading: _isSaving,
              onPressed: _isSaving ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
