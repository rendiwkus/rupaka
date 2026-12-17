import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';

/// Identitas visual logo resmi Rupaka (`assets/images/rupaka_logo.jpg`) + wordmark Space Grotesk.
class RupakaBrandMark extends StatelessWidget {
  const RupakaBrandMark({
    super.key,
    this.iconSize = 36,
    this.showWordmark = true,
    this.wordmarkSize = 24,
  });

  static const String logoAssetPath = 'assets/images/rupaka_logo.jpg';

  final double iconSize;
  final bool showWordmark;
  final double wordmarkSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: AppColors.brandCream,
            borderRadius: BorderRadius.circular(iconSize * 0.24),
            border: Border.all(color: colors.border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            logoAssetPath,
            fit: BoxFit.cover,
            semanticLabel: 'Logo Rupaka',
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.palette_outlined,
              size: iconSize * 0.55,
              color: AppColors.brandForest,
            ),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          Text(
            AppConstants.appName,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: wordmarkSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ],
    );
  }
}
