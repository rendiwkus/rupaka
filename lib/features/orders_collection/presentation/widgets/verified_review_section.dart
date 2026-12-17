import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../providers/review_provider.dart';

/// Membuka sheet form Verified Review dengan `ReviewProvider` terikat aman
/// karena modal bottom sheet berada di route overlay terpisah.
Future<bool?> showVerifiedReviewSheet({
  required BuildContext context,
  required ReviewProvider reviewProvider,
  required String artworkId,
  required String artworkTitle,
  required String orderId,
  required String buyerId,
}) {
  reviewProvider.clearError();
  return showRupakaSheet<bool>(
    context: context,
    title: 'Beri Ulasan Terverifikasi',
    builder: (sheetContext) => ChangeNotifierProvider<ReviewProvider>.value(
      value: reviewProvider,
      child: VerifiedReviewSection(
        artworkId: artworkId,
        artworkTitle: artworkTitle,
        orderId: orderId,
        buyerId: buyerId,
        onSubmitted: () => Navigator.of(sheetContext).pop(true),
      ),
    ),
  );
}

/// Form ulasan terverifikasi (rating bintang 1–5 + komentar minimal 5 karakter) (T25).
class VerifiedReviewSection extends StatefulWidget {
  const VerifiedReviewSection({
    super.key,
    required this.artworkId,
    required this.artworkTitle,
    required this.orderId,
    required this.buyerId,
    this.onSubmitted,
  });

  final String artworkId;
  final String artworkTitle;
  final String orderId;
  final String buyerId;
  final VoidCallback? onSubmitted;

  @override
  State<VerifiedReviewSection> createState() => _VerifiedReviewSectionState();
}

class _VerifiedReviewSectionState extends State<VerifiedReviewSection> {
  static const List<String> _ratingLabels = [
    'Pilih jumlah bintang (1–5)',
    'Sangat Kurang',
    'Kurang',
    'Cukup',
    'Bagus',
    'Sangat Bagus',
  ];

  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  int _rating = 0;
  bool _showRatingError = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final isCommentValid = _formKey.currentState?.validate() ?? false;
    if (_rating < 1 || _rating > 5) {
      setState(() => _showRatingError = true);
      return;
    }
    if (!isCommentValid) return;

    final provider = context.read<ReviewProvider>();
    final review = await provider.submitReview(
      artworkId: widget.artworkId,
      orderId: widget.orderId,
      buyerId: widget.buyerId,
      rating: _rating,
      comment: _commentController.text,
    );
    if (!mounted) return;

    if (review != null) {
      HapticFeedback.lightImpact();
      showRupakaSnackBar(
        context,
        message: 'Ulasan terverifikasi berhasil dikirim.',
        type: RupakaSnackBarType.success,
      );
      widget.onSubmitted?.call();
    } else {
      showRupakaSnackBar(
        context,
        message: provider.errorMessage ?? 'Gagal mengirim ulasan.',
        type: RupakaSnackBarType.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final isSubmitting = context.select<ReviewProvider, bool>(
      (provider) => provider.isSubmitting,
    );
    final providerError = context.select<ReviewProvider, String?>(
      (provider) => provider.errorMessage,
    );

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.artworkTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.verified_rounded,
                  size: 15,
                  color: colors.success,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Ulasan ini ditandai sebagai Pembeli Terverifikasi.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Penilaian Karya',
              style: textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              children: List.generate(5, (index) {
                final star = index + 1;
                final filled = star <= _rating;
                return IconButton(
                  tooltip: '$star bintang',
                  constraints: const BoxConstraints(
                    minWidth: AppTheme.minTouchTarget,
                    minHeight: AppTheme.minTouchTarget,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: isSubmitting
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _rating = star;
                            _showRatingError = false;
                          });
                        },
                  icon: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 32,
                    color: filled ? colors.warning : colors.textSecondary,
                  ),
                );
              }),
            ),
            Text(
              _showRatingError
                  ? 'Rating wajib dipilih antara 1 sampai 5 bintang.'
                  : _ratingLabels[_rating],
              style: textTheme.bodySmall?.copyWith(
                color: _showRatingError ? colors.danger : colors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Komentar',
              style: textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _commentController,
              enabled: !isSubmitting,
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                hintText:
                    'Bagikan kualitas file, kesesuaian karya, atau pengalaman Anda...',
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Komentar ulasan wajib diisi.';
                }
                if (trimmed.length < AppConstants.minReviewCommentLength) {
                  return 'Komentar minimal ${AppConstants.minReviewCommentLength} karakter.';
                }
                return null;
              },
            ),
            if (providerError != null) ...[
              const SizedBox(height: 8),
              Text(
                providerError,
                style: textTheme.bodySmall?.copyWith(color: colors.danger),
              ),
            ],
            const SizedBox(height: 16),
            RupakaButton(
              label: 'Kirim Ulasan',
              icon: Icons.send_rounded,
              isLoading: isSubmitting,
              onPressed: isSubmitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
