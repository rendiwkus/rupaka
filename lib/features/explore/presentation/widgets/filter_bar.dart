import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/explore_provider.dart';

/// Bar pencarian real-time (debounce 350ms) + filter kategori, harga, dan jenis lisensi.
class FilterBar extends StatefulWidget {
  const FilterBar({
    super.key,
    required this.searchQuery,
    required this.selectedCategory,
    required this.selectedPriceFilter,
    required this.selectedLicense,
    required this.onSearchChanged,
    required this.onSearchCleared,
    required this.onCategorySelected,
    required this.onPriceFilterSelected,
    required this.onLicenseSelected,
    this.trailingFilter,
  });

  final String searchQuery;
  final String? selectedCategory;
  final ExplorePriceFilter selectedPriceFilter;
  final String? selectedLicense;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchCleared;
  final ValueChanged<String?> onCategorySelected;
  final ValueChanged<ExplorePriceFilter> onPriceFilterSelected;
  final ValueChanged<String?> onLicenseSelected;

  /// Slot opsional di ujung baris filter sekunder (misal chip GPS "Terdekat" pada T09).
  final Widget? trailingFilter;

  @override
  State<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<FilterBar> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant FilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sinkronkan input saat `resetFilters()` dipicu dari luar FilterBar.
    if (widget.searchQuery != oldWidget.searchQuery &&
        widget.searchQuery.isEmpty &&
        _searchController.text.isNotEmpty) {
      _searchController.clear();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleClear() {
    _searchController.clear();
    setState(() {});
    widget.onSearchCleared();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.rupakaColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(
          bottom: BorderSide(color: colors.border, width: 1),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTheme.minTouchTarget,
            ),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                setState(() {});
                widget.onSearchChanged(value);
              },
              style: theme.textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Cari judul atau deskripsi karya...',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: colors.textSecondary,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: _handleClear,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: colors.textSecondary,
                        ),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Baris 1: Chip Kategori (Semua + 5 kategori resmi)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ExploreFilterChip(
                  label: 'Semua',
                  selected: widget.selectedCategory == null,
                  onTap: () => widget.onCategorySelected(null),
                ),
                for (final category in ArtworkCategory.values) ...[
                  const SizedBox(width: 8),
                  _ExploreFilterChip(
                    label: category.label,
                    selected: widget.selectedCategory == category.value,
                    onTap: () => widget.onCategorySelected(category.value),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Baris 2: Filter Harga (Semua / Gratis / Berbayar) + Jenis Lisensi
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < ExplorePriceFilter.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _ExploreFilterChip(
                    label: ExplorePriceFilter.values[i].label,
                    selected: widget.selectedPriceFilter ==
                        ExplorePriceFilter.values[i],
                    onTap: () => widget.onPriceFilterSelected(
                      ExplorePriceFilter.values[i],
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: SizedBox(
                    height: 20,
                    child: VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: colors.border,
                    ),
                  ),
                ),
                _ExploreFilterChip(
                  label: 'Semua Lisensi',
                  selected: widget.selectedLicense == null,
                  onTap: () => widget.onLicenseSelected(null),
                ),
                for (final license in LicenseType.values) ...[
                  const SizedBox(width: 8),
                  _ExploreFilterChip(
                    label: license.shortLabel,
                    selected: widget.selectedLicense == license.value,
                    onTap: () => widget.onLicenseSelected(license.value),
                  ),
                ],
                if (widget.trailingFilter != null) ...[
                  const SizedBox(width: 8),
                  widget.trailingFilter!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreFilterChip extends StatelessWidget {
  const _ExploreFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = context.rupakaColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final backgroundColor =
        selected ? colorScheme.primary : colors.surface;
    final borderColor =
        selected ? colorScheme.primary : colors.border;
    final labelColor =
        selected ? colorScheme.onPrimary : colors.textPrimary;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusChip),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(
            minWidth: AppTheme.minTouchTarget,
            minHeight: AppTheme.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusChip),
            border: Border.all(color: borderColor, width: 1),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: labelColor,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

