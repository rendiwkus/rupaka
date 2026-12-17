import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth_profile/presentation/screens/profile_screen.dart';
import '../../features/explore/presentation/screens/explore_screen.dart';
import '../../features/orders_collection/presentation/screens/activity_screen.dart';
import '../../features/publish/presentation/screens/publish_screen.dart';
import '../theme/app_colors.dart';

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
      widget.exploreTab ?? const ExploreScreen(),
      widget.publishTab ?? const PublishScreen(),
      widget.activityTab ?? const ActivityScreen(),
      widget.profileTab ?? const ProfileScreen(),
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
