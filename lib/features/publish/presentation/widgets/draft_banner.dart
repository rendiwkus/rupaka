import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../data/draft_storage_service.dart';

/// Banner pemulihan draf lokal pada bagian atas `PublishScreen` (FR-14).
class DraftBanner extends StatelessWidget {
  const DraftBanner({
    super.key,
    required this.draft,
    required this.onRestore,
    required this.onDiscard,
    this.enabled = true,
  });

  final PublishDraft draft;
  final VoidCallback onRestore;
  final VoidCallback onDiscard;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final savedTitle = draft.title.trim();
    final savedLabel = RupakaFormatters.formatDateTime(draft.savedAt);

    return Container(
      key: const Key('publish-draft-banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.edit_note_rounded,
                size: 22,
                color: colors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Draf Terakhir Tersimpan',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      savedTitle.isNotEmpty
                          ? '"$savedTitle" • Disimpan $savedLabel'
                          : 'Disimpan $savedLabel',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              RupakaButton(
                key: const Key('restore-draft-button'),
                label: 'Pulihkan Draf',
                icon: Icons.restore_rounded,
                isFullWidth: false,
                onPressed: enabled ? onRestore : null,
              ),
              RupakaButton(
                key: const Key('discard-draft-button'),
                label: 'Hapus',
                icon: Icons.delete_outline_rounded,
                variant: RupakaButtonVariant.outlined,
                isFullWidth: false,
                onPressed: enabled ? onDiscard : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
