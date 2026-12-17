import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth_profile/presentation/providers/auth_provider.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import '../widgets/rupaka_button.dart';
import '../widgets/rupaka_overlays.dart';
import '../widgets/rupaka_state_views.dart';

/// Kerangka navigasi utama Rupaka dengan Bottom Navigation 4 tab:
/// Explore (Anggota 2), Publish (Anggota 3), Aktivitas (Anggota 5), Profil (Anggota 1).
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    this.initialIndex = 0,
    this.exploreTab,
    this.publishTab,
    this.activityTab,
    this.profileTab,
  });

  final int initialIndex;
  final Widget? exploreTab;
  final Widget? publishTab;
  final Widget? activityTab;
  final Widget? profileTab;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 3);
  }

  void _onSelectTab(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    final tabs = [
      widget.exploreTab ??
          const _ModuleTabPlaceholder(
            title: 'Explore',
            moduleOwner: 'Anggota 2 — Galeri Explore, Filter & GPS',
            description:
                'Katalog karya digital, pencarian, filter lisensi, dan mode offline akan tampil di tab ini.',
            icon: Icons.explore_outlined,
          ),
      widget.publishTab ??
          const _ModuleTabPlaceholder(
            title: 'Publish',
            moduleOwner: 'Anggota 3 — Publikasi Karya & Draf Lokal',
            description:
                'Formulir unggah pratinjau, file asli (PNG/JPG/PDF/ZIP), lokasi GPS, dan Karyaku akan tampil di tab ini.',
            icon: Icons.add_box_outlined,
          ),
      widget.activityTab ??
          const _ModuleTabPlaceholder(
            title: 'Aktivitas',
            moduleOwner: 'Anggota 5 — Koleksi Saya & Pesanan Masuk',
            description:
                'Daftar koleksi berlisensi, sertifikat offline, verifikasi pesanan masuk, dan ulasan terverifikasi akan tampil di tab ini.',
            icon: Icons.receipt_long_outlined,
          ),
      widget.profileTab ?? const _ProfileTabPlaceholder(),
    ];

    return Scaffold(
      backgroundColor: colors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: colors.border, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onSelectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_box_outlined),
              selectedIcon: Icon(Icons.add_box_rounded),
              label: 'Publish',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Aktivitas',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleTabPlaceholder extends StatelessWidget {
  const _ModuleTabPlaceholder({
    required this.title,
    required this.moduleOwner,
    required this.description,
    required this.icon,
  });

  final String title;
  final String moduleOwner;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: RupakaEmptyState(
        icon: icon,
        title: moduleOwner,
        description: description,
      ),
    );
  }
}

/// Placeholder ringan tab Profil sebelum T04 di-merge, tetap menyediakan toggle tema & logout aman.
class _ProfileTabPlaceholder extends StatelessWidget {
  const _ProfileTabPlaceholder();

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showRupakaDialog(
      context: context,
      title: 'Keluar dari Rupaka?',
      message:
          'Sesi akun Anda akan ditutup. Anda dapat masuk kembali kapan saja.',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final themeProvider = context.watch<ThemeProvider>();
    final auth = context.watch<AuthProvider>();
    final isDark = themeProvider.isDarkActive(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  auth.currentUser?.email ?? 'Akun Rupaka',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Pengaturan profil lengkap, QRIS kreator, dan halaman Tentang Rupaka dilanjutkan di T04–T05.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              side: BorderSide(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              title: Text('Mode Gelap', style: textTheme.titleSmall),
              subtitle: Text(
                isDark ? 'Warm Obsidian Studio' : 'Warm Paper Gallery',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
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
          const SizedBox(height: 20),
          RupakaButton(
            label: 'Keluar',
            icon: Icons.logout_rounded,
            variant: RupakaButtonVariant.outlined,
            isLoading: auth.isLoading,
            onPressed: () => _confirmLogout(context),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '${AppConstants.appName} v${AppConstants.appVersion}',
              style: AppTheme.monoStyle(
                context,
                fontSize: 12,
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
