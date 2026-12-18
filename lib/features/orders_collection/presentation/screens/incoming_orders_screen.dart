import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/rupaka_state_views.dart';
import '../../../../models/order_model.dart';
import '../../../auth_profile/presentation/providers/auth_provider.dart';
import '../../data/orders_collection_helpers.dart';
import '../providers/incoming_orders_provider.dart';
import '../widgets/order_verification_card.dart';

/// Layar Pesanan Masuk kreator dengan filter status, zoom bukti transfer,
/// dan verifikasi atomik via RPC `approve_rupaka_order` / `reject_rupaka_order` (T21–T22).
class IncomingOrdersScreen extends StatefulWidget {
  const IncomingOrdersScreen({
    super.key,
    this.creatorId,
    this.showAppBar = false,
  });

  final String? creatorId;
  final bool showAppBar;

  @override
  State<IncomingOrdersScreen> createState() => _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends State<IncomingOrdersScreen> {
  static const List<(String value, String label)> _filters = [
    ('all', 'Semua'),
    ('pending', 'Menunggu'),
    ('approved', 'Disetujui'),
    ('rejected', 'Ditolak'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<IncomingOrdersProvider>();
      if (!provider.hasLoaded && !provider.isLoading) {
        final creatorId = _resolveCreatorId();
        if (creatorId != null) {
          provider.loadOrders(creatorId);
        }
      }
    });
  }

  String? _resolveCreatorId() {
    if (widget.creatorId != null) return widget.creatorId;
    try {
      return context.read<AuthProvider>().currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  Future<void> _reload() async {
    final creatorId = _resolveCreatorId();
    if (creatorId == null || creatorId.isEmpty) return;
    await context.read<IncomingOrdersProvider>().loadOrders(creatorId);
  }

  Future<void> _previewProof(OrderModel order) async {
    final url = order.paymentProofSignedUrl;
    if (url == null || url.isEmpty) return;
    final buyer = order.buyerName ?? 'Pembeli';
    final amount = RupakaFormatters.formatRupiah(order.amount);
    await showRupakaImageLightbox(
      context: context,
      imageProvider: CachedNetworkImageProvider(url),
      heroTag: 'order-proof-${order.id}',
      caption: 'Bukti transfer • $buyer • $amount',
    );
  }

  Future<void> _handleApprove(OrderModel order) async {
    final isExclusive = order.artworkLicenseType == LicenseType.exclusive.value;

    if (isExclusive) {
      final confirmed = await showRupakaDialog(
        context: context,
        title: 'Setujui Pesanan Eksklusif?',
        message:
            'Karya "${order.artworkTitle ?? 'ini'}" akan otomatis berstatus Sold Out '
            'permanen dan seluruh pesanan pending lainnya untuk karya yang sama '
            'akan ditolak otomatis.',
        confirmLabel: 'Ya, Setujui',
        cancelLabel: 'Batal',
      );
      if (confirmed != true || !mounted) return;
    }

    final provider = context.read<IncomingOrdersProvider>();
    final updated = await provider.approveOrder(order.id);
    if (!mounted) return;

    if (updated != null) {
      HapticFeedback.lightImpact();
      final code = updated.licenseCode;
      final suffix = code != null && code.isNotEmpty ? ' • $code' : '';
      showRupakaSnackBar(
        context,
        message: isExclusive
            ? 'Pesanan eksklusif disetujui & karya kini Sold Out$suffix.'
            : 'Pesanan berhasil disetujui$suffix.',
        type: RupakaSnackBarType.success,
      );
    } else {
      showRupakaSnackBar(
        context,
        message: provider.actionErrorMessage ?? 'Gagal menyetujui pesanan.',
        type: RupakaSnackBarType.danger,
      );
    }
  }

  Future<void> _handleReject(OrderModel order) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();
    try {
      final confirmed = await showRupakaDialog(
        context: context,
        title: 'Tolak Pesanan?',
        message:
            'Berikan alasan penolakan yang jelas untuk pembeli ('
            '${AppConstants.minRejectionReasonLength}–$maxRejectionReasonLength karakter).',
        confirmLabel: 'Tolak',
        cancelLabel: 'Batal',
        isDestructive: true,
        canConfirm: () => formKey.currentState?.validate() ?? false,
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: TextFormField(
              controller: controller,
              minLines: 2,
              maxLines: 3,
              maxLength: maxRejectionReasonLength,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Contoh: Nominal transfer tidak sesuai harga karya.',
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Alasan penolakan wajib diisi.';
                }
                if (trimmed.length < AppConstants.minRejectionReasonLength) {
                  return 'Minimal ${AppConstants.minRejectionReasonLength} karakter.';
                }
                if (trimmed.length > maxRejectionReasonLength) {
                  return 'Maksimal $maxRejectionReasonLength karakter.';
                }
                return null;
              },
            ),
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
      final reason = controller.text.trim();
      final provider = context.read<IncomingOrdersProvider>();
      final updated = await provider.rejectOrder(order.id, reason);
      if (!mounted) return;

      if (updated != null) {
        HapticFeedback.lightImpact();
        showRupakaSnackBar(
          context,
          message: 'Pesanan berhasil ditolak.',
          type: RupakaSnackBarType.info,
        );
      } else {
        showRupakaSnackBar(
          context,
          message: provider.actionErrorMessage ?? 'Gagal menolak pesanan.',
          type: RupakaSnackBarType.danger,
        );
      }
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final provider = context.watch<IncomingOrdersProvider>();

    final body = Column(
      children: [
        _StatusFilterBar(
          filters: _filters,
          selectedValue: provider.statusFilter,
          countFor: provider.hasLoaded ? provider.countForFilter : null,
          onSelected: provider.setStatusFilter,
        ),
        Expanded(child: _buildContent(provider)),
      ],
    );

    if (!widget.showAppBar) {
      return ColoredBox(color: colors.background, child: body);
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Pesanan Masuk')),
      body: body,
    );
  }

  Widget _buildContent(IncomingOrdersProvider provider) {
    if (provider.isLoading && provider.orders.isEmpty) {
      return const SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        child: OrderListSkeleton(itemCount: 4),
      );
    }

    if (provider.errorMessage != null && provider.orders.isEmpty) {
      return RupakaErrorView(
        title: 'Gagal Memuat Pesanan',
        message: provider.errorMessage!,
        onRetry: _reload,
      );
    }

    final visible = provider.filteredOrders;
    if (visible.isEmpty) {
      final isFiltered = provider.statusFilter != 'all';
      return RefreshIndicator(
        onRefresh: provider.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 64),
            RupakaEmptyState(
              icon: isFiltered
                  ? Icons.filter_list_off_rounded
                  : Icons.receipt_long_outlined,
              title: isFiltered
                  ? 'Tidak Ada Pesanan di Filter Ini'
                  : 'Belum Ada Pesanan Masuk',
              description: isFiltered
                  ? 'Coba pilih status lain atau tampilkan semua pesanan.'
                  : 'Saat pembeli mengklaim atau membeli karya Anda, daftar pesanan akan muncul di sini.',
              actionLabel: isFiltered ? 'Reset Filter' : null,
              onAction: isFiltered
                  ? () => provider.setStatusFilter('all')
                  : null,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = visible[index];
          return OrderVerificationCard(
            order: order,
            isProcessing: provider.isProcessingOrder(order.id),
            disableActions: provider.isProcessingAny,
            onPreviewProof: () => _previewProof(order),
            onApprove: () => _handleApprove(order),
            onReject: () => _handleReject(order),
          );
        },
      ),
    );
  }
}

class _StatusFilterBar extends StatelessWidget {
  const _StatusFilterBar({
    required this.filters,
    required this.selectedValue,
    required this.onSelected,
    this.countFor,
  });

  final List<(String value, String label)> filters;
  final String selectedValue;
  final ValueChanged<String> onSelected;
  final int Function(String value)? countFor;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          for (var i = 0; i < filters.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Builder(
              builder: (_) {
                final (value, label) = filters[i];
                final selected = value == selectedValue;
                final count = countFor?.call(value);
                final text =
                    count != null && count > 0 ? '$label ($count)' : label;

                return Semantics(
                  button: true,
                  selected: selected,
                  child: Material(
                    color: selected
                        ? colors.primary.withValues(alpha: 0.14)
                        : colors.surfaceVariant,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                      side: BorderSide(
                        color: selected ? colors.primary : colors.border,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelected(value),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: AppTheme.minTouchTarget,
                          minHeight: AppTheme.minTouchTarget,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Center(
                            child: Text(
                              text,
                              style: textTheme.labelMedium?.copyWith(
                                color: selected
                                    ? colors.primary
                                    : colors.textPrimary,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
