import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth_profile/presentation/providers/auth_provider.dart';
import '../providers/collection_provider.dart';
import '../providers/incoming_orders_provider.dart';
import '../providers/review_provider.dart';
import 'collection_screen.dart';
import 'incoming_orders_screen.dart';

/// Wrapper layar Tab 3 (`Aktivitas`) pada `MainShellScreen` yang menggabungkan
/// `Koleksi Saya` dan `Pesanan Masuk` dengan segmented tab switcher (T23).
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({
    super.key,
    this.initialTabIndex = 0,
    this.collectionProvider,
    this.incomingOrdersProvider,
    this.reviewProvider,
  });

  final int initialTabIndex;
  final CollectionProvider? collectionProvider;
  final IncomingOrdersProvider? incomingOrdersProvider;
  final ReviewProvider? reviewProvider;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _lastUserId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    )..addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  void _selectTab(int index) {
    if (_tabController.index == index) return;
    HapticFeedback.selectionClick();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _tabController.index = index;
    } else {
      _tabController.animateTo(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    String? currentUserId;
    try {
      currentUserId = context.select<AuthProvider, String?>(
        (auth) => auth.currentUser?.id,
      );
    } on ProviderNotFoundException {
      currentUserId = null;
    }

    if (_lastUserId != null && _lastUserId != currentUserId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.collectionProvider?.clearState();
        widget.incomingOrdersProvider?.clearState();
        widget.reviewProvider?.clearState();
      });
    }
    _lastUserId = currentUserId;

    return MultiProvider(
      key: ValueKey<String?>(currentUserId),
      providers: [
        if (widget.collectionProvider != null)
          ChangeNotifierProvider<CollectionProvider>.value(
            value: widget.collectionProvider!,
          )
        else
          ChangeNotifierProvider<CollectionProvider>(
            create: (_) => CollectionProvider(),
          ),
        if (widget.incomingOrdersProvider != null)
          ChangeNotifierProvider<IncomingOrdersProvider>.value(
            value: widget.incomingOrdersProvider!,
          )
        else
          ChangeNotifierProvider<IncomingOrdersProvider>(
            create: (_) => IncomingOrdersProvider(),
          ),
        if (widget.reviewProvider != null)
          ChangeNotifierProvider<ReviewProvider>.value(
            value: widget.reviewProvider!,
          )
        else
          ChangeNotifierProvider<ReviewProvider>(
            create: (_) => ReviewProvider(),
          ),
      ],
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(title: const Text('Aktivitas')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: _ActivitySegmentedBar(
                selectedIndex: _tabController.index,
                onSelect: _selectTab,
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  CollectionScreen(),
                  IncomingOrdersScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivitySegmentedBar extends StatelessWidget {
  const _ActivitySegmentedBar({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Koleksi Saya',
              selected: selectedIndex == 0,
              onTap: () => onSelect(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: 'Pesanan Masuk',
              selected: selectedIndex == 1,
              onTap: () => onSelect(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: selected ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppTheme.minTouchTarget,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: selected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                    border: Border.all(color: colors.border),
                  )
                : null,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(
                color: selected ? colors.textPrimary : colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
