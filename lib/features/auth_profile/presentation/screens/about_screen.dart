import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/rupaka_brand_mark.dart';

class _TeamMember {
  const _TeamMember({
    required this.order,
    required this.name,
    required this.nim,
    required this.role,
    this.isLeader = false,
  });

  final int order;
  final String name;
  final String nim;
  final String role;
  final bool isLeader;
}

/// Layar Tentang Rupaka (FR-05): deskripsi singkat, versi aplikasi, institusi Undiksha,
/// dan daftar lengkap 5 anggota tim pengembang beserta NIM dan peran.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _institution =
      'UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)';

  static const List<_TeamMember> _teamMembers = [
    _TeamMember(
      order: 1,
      name: 'Rendi Wija Kusuma',
      nim: '2415051045',
      role:
          'Ketua: Fondasi, Auth, Navigasi, Profil QRIS, Theme Light/Dark, About & Rilis APK',
      isLeader: true,
    ),
    _TeamMember(
      order: 2,
      name: 'I Kadek Brilianta Prawira Arta',
      nim: '2415052013',
      role: 'Explore, Pencarian, Filter, GPS Terdekat & Cache Offline',
    ),
    _TeamMember(
      order: 3,
      name: 'Ni Komang Tri Lindyasari',
      nim: '2415051017',
      role: 'Form Publish, Upload Gambar/File Asli, GPS, Draf Lokal & Karyaku',
    ),
    _TeamMember(
      order: 4,
      name: 'Gena Anggarani',
      nim: '2415051038',
      role:
          'Detail Karya Watermark, Lisensi, Klaim Gratis + Traktir QRIS, Checkout & Notifikasi',
    ),
    _TeamMember(
      order: 5,
      name: 'I Ketut Alit Junaedi Wardana',
      nim: '2415051050',
      role:
          'Pesanan Masuk (RPC + Auto Sold Out), Koleksi RLS, Sertifikat Offline & Verified Review',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Tentang Rupaka'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // Identitas Aplikasi (tanpa nested card, border 1px)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const RupakaBrandMark(iconSize: 36, wordmarkSize: 22),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceVariant,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusChip),
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          'v${AppConstants.appVersion}',
                          style: AppTheme.monoStyle(
                            context,
                            fontSize: 12,
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppConstants.appTagline,
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rupaka adalah ruang etalase dan marketplace karya digital kreatif '
                    '(ilustrasi, template desain, fotografi, preset, dan e-book) dengan tiga tingkat '
                    'lisensi transparan, pembayaran QRIS langsung, proteksi file asli berbasis RLS, '
                    'dan sertifikat hak guna offline.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Divider(color: colors.border),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.school_outlined,
                        size: 18,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _institution,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Daftar 5 Anggota Tim (1 kontainer berborder 1px + divider 1px, tanpa nested cards)
            Text('Tim Pengembang', style: textTheme.titleMedium),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _teamMembers.length; i++) ...[
                    _TeamMemberRow(member: _teamMembers[i]),
                    if (i < _teamMembers.length - 1)
                      Divider(color: colors.border),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamMemberRow extends StatelessWidget {
  const _TeamMemberRow({required this.member});

  final _TeamMember member;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: member.isLeader
                  ? colors.primary.withValues(alpha: 0.14)
                  : colors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppTheme.radiusChip),
              border: Border.all(
                color: member.isLeader
                    ? colors.primary.withValues(alpha: 0.4)
                    : colors.border,
              ),
            ),
            child: Text(
              '${member.order}',
              style: AppTheme.monoStyle(
                context,
                fontSize: 13,
                color: member.isLeader ? colors.primary : colors.textPrimary,
              ),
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
                    Text(
                      member.name,
                      style: textTheme.titleSmall,
                    ),
                    Text(
                      member.nim,
                      style: AppTheme.monoStyle(
                        context,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  member.role,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
