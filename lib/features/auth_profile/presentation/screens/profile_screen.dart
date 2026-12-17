import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/rupaka_state_views.dart';
import '../../../../models/profile_model.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/auth_form_field.dart';

/// Layar Profil Pengguna (FR-04): avatar, edit profil, toggle Light/Dark Mode,
/// kartu status QRIS kreator, pintasan Karyaku & Tentang Rupaka, serta Keluar.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final _cityController = TextEditingController();

  String? _loadedProfileId;
  String? _syncedFingerprint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureProfileLoaded());
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _ensureProfileLoaded({bool force = false}) async {
    if (!mounted) return;
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;

    final profileProvider = context.read<ProfileProvider>();
    if (!force &&
        _loadedProfileId == userId &&
        profileProvider.profile != null) {
      return;
    }

    _loadedProfileId = userId;
    await profileProvider.loadProfile(userId);
  }

  void _syncControllersIfNeeded(ProfileModel profile) {
    final fingerprint =
        '${profile.id}|${profile.fullName}|${profile.username}|${profile.bio}|${profile.city ?? ''}';
    if (_syncedFingerprint == fingerprint) return;
    _syncedFingerprint = fingerprint;
    _fullNameController.text = profile.fullName;
    _usernameController.text = profile.username;
    _bioController.text = profile.bio;
    _cityController.text = profile.city ?? '';
  }

  Future<void> _pickAvatarSource() async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;

    final source = await showRupakaSheet<ImageSource>(
      context: context,
      title: 'Pilih Foto Profil',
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
              subtitle: const Text('Gunakan kamera perangkat'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        );
      },
    );

    if (source == null || !mounted) return;

    final provider = context.read<ProfileProvider>();
    final success = await provider.pickAndUploadAvatar(
      userId: userId,
      source: source,
    );
    if (!mounted) return;

    if (success) {
      showRupakaSnackBar(
        context,
        message: 'Foto profil berhasil diperbarui.',
        type: RupakaSnackBarType.success,
      );
    } else if (provider.actionError != null) {
      showRupakaSnackBar(
        context,
        message: provider.actionError!,
        type: RupakaSnackBarType.danger,
      );
    }
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;

    final provider = context.read<ProfileProvider>();
    final success = await provider.updateProfile(
      userId: userId,
      fullName: _fullNameController.text,
      username: _usernameController.text,
      bio: _bioController.text,
      city: _cityController.text,
    );
    if (!mounted) return;

    if (success) {
      showRupakaSnackBar(
        context,
        message: 'Profil berhasil disimpan.',
        type: RupakaSnackBarType.success,
      );
    } else if (provider.actionError != null) {
      showRupakaSnackBar(
        context,
        message: provider.actionError!,
        type: RupakaSnackBarType.danger,
      );
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showRupakaDialog(
      context: context,
      title: 'Keluar dari Rupaka?',
      message:
          'Sesi akun Anda akan ditutup. Anda dapat masuk kembali kapan saja.',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    context.read<ProfileProvider>().clearState();
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkActive(context);

    final profile = profileProvider.profile;
    if (profile != null) {
      _syncControllersIfNeeded(profile);
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: _buildBody(
        context: context,
        colors: colors,
        textTheme: textTheme,
        auth: auth,
        profileProvider: profileProvider,
        themeProvider: themeProvider,
        isDark: isDark,
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required RupakaColors colors,
    required TextTheme textTheme,
    required AuthProvider auth,
    required ProfileProvider profileProvider,
    required ThemeProvider themeProvider,
    required bool isDark,
  }) {
    if (profileProvider.isLoading && profileProvider.profile == null) {
      return const OrderListSkeleton(itemCount: 4);
    }

    if (profileProvider.errorMessage != null && profileProvider.profile == null) {
      return RupakaErrorView(
        message: profileProvider.errorMessage!,
        onRetry: () => _ensureProfileLoaded(force: true),
      );
    }

    final profile = profileProvider.profile;
    final displayName =
        (profile?.fullName.isNotEmpty ?? false) ? profile!.fullName : 'Kreator Rupaka';
    final displayUsername =
        (profile?.username.isNotEmpty ?? false) ? '@${profile!.username}' : (auth.currentUser?.email ?? '');
    final displayCity = profile?.city?.trim();
    final hasQris = profile?.hasQris ?? false;

    return RefreshIndicator(
      color: colors.primary,
      onRefresh: () => _ensureProfileLoaded(force: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Header Profil (Avatar + Identitas)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                _ProfileAvatar(
                  imageUrl: profile?.avatarSignedUrl,
                  fallbackName: displayName,
                  isUploading: profileProvider.isUploadingAvatar,
                  onEditPressed: _pickAvatarSource,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        displayUsername,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.monoStyle(
                          context,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: colors.textSecondary,
                        ),
                      ),
                      if (displayCity != null && displayCity.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                displayCity,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Toggle Light / Dark Mode
          Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              side: BorderSide(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: Text('Mode Gelap', style: textTheme.titleSmall),
              subtitle: Text(
                isDark ? 'Warm Obsidian Studio' : 'Warm Paper Gallery',
                style: textTheme.bodySmall,
              ),
              secondary: Icon(
                isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                color: colors.primary,
              ),
              value: isDark,
              onChanged: (_) => themeProvider.toggleTheme(
                currentBrightness: Theme.of(context).brightness,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Kartu Status QRIS Kreator -> QrisSetupScreen
          Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              side: BorderSide(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.qrisSetup),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: (hasQris ? colors.success : colors.warning)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                      ),
                      child: Icon(
                        Icons.qr_code_2_rounded,
                        color: hasQris ? colors.success : colors.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text('QRIS Kreator', style: textTheme.titleSmall),
                              _QrisStatusPill(isConfigured: hasQris),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hasQris
                                ? 'Siap menerima pembayaran karya berbayar & traktir.'
                                : 'Unggah QRIS agar bisa menjual karya berbayar.',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Form Edit Profil
          Text('Edit Profil', style: textTheme.titleMedium),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: colors.border),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthFormField(
                    label: 'Nama Lengkap',
                    controller: _fullNameController,
                    hintText: 'Nama tampilan kreator',
                    prefixIcon: Icons.person_outline_rounded,
                    enabled: !profileProvider.isSaving,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Nama lengkap wajib diisi.';
                      if (text.length < 3) {
                        return 'Nama lengkap minimal 3 karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  AuthFormField(
                    label: 'Username',
                    controller: _usernameController,
                    hintText: 'nama_kreator',
                    helperText: 'Huruf kecil, angka, atau garis bawah (_).',
                    prefixIcon: Icons.alternate_email_rounded,
                    enabled: !profileProvider.isSaving,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Username wajib diisi.';
                      if (text.length < 3) return 'Username minimal 3 karakter.';
                      if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(text)) {
                        return 'Gunakan hanya huruf, angka, dan garis bawah (_).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Bio',
                    style: textTheme.labelLarge?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _bioController,
                    enabled: !profileProvider.isSaving,
                    maxLines: 3,
                    maxLength: 160,
                    style: textTheme.bodyMedium,
                    decoration: const InputDecoration(
                      hintText: 'Ceritakan bidang karya digital Anda secara singkat',
                    ),
                  ),
                  const SizedBox(height: 10),
                  AuthFormField(
                    label: 'Kota',
                    controller: _cityController,
                    hintText: 'Contoh: Singaraja, Bali',
                    prefixIcon: Icons.location_city_outlined,
                    enabled: !profileProvider.isSaving,
                  ),
                  const SizedBox(height: 18),
                  RupakaButton(
                    label: 'Simpan Perubahan',
                    icon: Icons.check_rounded,
                    isLoading: profileProvider.isSaving,
                    onPressed: profileProvider.isSaving ? null : _saveProfile,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Pintasan Menu (Karyaku & Tentang Rupaka)
          Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              side: BorderSide(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.collections_bookmark_outlined,
                    color: colors.textPrimary,
                  ),
                  title: Text('Karyaku', style: textTheme.titleSmall),
                  subtitle: Text(
                    'Kelola karya aktif, terjual, dan arsip Anda',
                    style: textTheme.bodySmall,
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary,
                  ),
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.myArtworks),
                ),
                Divider(color: colors.border),
                ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: colors.textPrimary,
                  ),
                  title: Text('Tentang Rupaka', style: textTheme.titleSmall),
                  subtitle: Text(
                    'Tim pengembang & versi v${AppConstants.appVersion}',
                    style: textTheme.bodySmall,
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary,
                  ),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.about),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Tombol Keluar (Konfirmasi showRupakaDialog)
          RupakaButton(
            label: 'Keluar',
            icon: Icons.logout_rounded,
            variant: RupakaButtonVariant.outlined,
            isLoading: auth.isLoading,
            onPressed: auth.isLoading ? null : _confirmLogout,
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.imageUrl,
    required this.fallbackName,
    required this.isUploading,
    required this.onEditPressed,
  });

  final String? imageUrl;
  final String fallbackName;
  final bool isUploading;
  final VoidCallback onEditPressed;

  String get _initials {
    final parts = fallbackName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'R';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: 82,
      height: 82,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              shape: BoxShape.circle,
              border: Border.all(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl != null && imageUrl!.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: imageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => Center(
                      child: Text(
                        _initials,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    errorWidget: (_, _, _) => Center(
                      child: Text(
                        _initials,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  )
                : Center(
                    child: Text(
                      _initials,
                      style: textTheme.titleLarge?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ),
          ),
          if (isUploading)
            Positioned.fill(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colors.background.withValues(alpha: 0.72),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.primary,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            right: -10,
            bottom: -10,
            child: Semantics(
              button: true,
              label: 'Ubah foto profil',
              child: Tooltip(
                message: 'Ubah foto profil',
                child: InkResponse(
                  onTap: isUploading ? null : onEditPressed,
                  radius: 24,
                  child: SizedBox(
                    width: AppTheme.minTouchTarget,
                    height: AppTheme.minTouchTarget,
                    child: Center(
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.surface, width: 2),
                        ),
                        child: Icon(
                          Icons.camera_alt_outlined,
                          size: 16,
                          color: colors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrisStatusPill extends StatelessWidget {
  const _QrisStatusPill({required this.isConfigured});

  final bool isConfigured;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final accent = isConfigured ? colors.success : colors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        isConfigured ? 'Terpasang' : 'Belum Diatur',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
