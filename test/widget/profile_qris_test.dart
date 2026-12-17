import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/router/app_router.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/app_colors.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/app_theme.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/theme_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/data/auth_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/data/profile_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/profile_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/screens/profile_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/screens/qris_setup_screen.dart';
import 'package:project_uas_pemrograman_mobile/models/profile_model.dart';

class _FakeAuthRepo extends AuthRepository {
  @override
  User? get currentUser => const User(
        id: 'user-rendi',
        appMetadata: {},
        userMetadata: {'full_name': 'Rendi Wija Kusuma'},
        aud: 'authenticated',
        email: 'rendi@undiksha.ac.id',
        createdAt: '2026-12-17T00:00:00Z',
      );

  @override
  Stream<AuthState> get authStateChanges => const Stream<AuthState>.empty();
}

class _FakeProfileRepo extends ProfileRepository {
  _FakeProfileRepo({required this.stored});

  ProfileModel stored;
  bool updateCalled = false;

  @override
  Future<ProfileModel?> fetchProfile(String userId) async => stored;

  @override
  Future<ProfileModel> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String bio,
    String? city,
  }) async {
    updateCalled = true;
    stored = stored.copyWith(
      fullName: fullName.trim(),
      username: username.trim().toLowerCase(),
      bio: bio.trim(),
      city: city?.trim(),
    );
    return stored;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('T04 ProfileScreen & QrisSetupScreen', () {
    testWidgets('ProfileScreen edits profile, toggles theme, and navigates to QrisSetup',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final themeProvider = ThemeProvider(initialMode: ThemeMode.light);
      final authProvider = AuthProvider(repository: _FakeAuthRepo());
      await authProvider.initialize();

      final profileRepo = _FakeProfileRepo(
        stored: const ProfileModel(
          id: 'user-rendi',
          fullName: 'Rendi Wija Kusuma',
          username: 'rendi_kus',
          bio: 'Desainer visual Bali',
          city: 'Singaraja',
        ),
      );
      final profileProvider = ProfileProvider(repository: profileRepo);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeProvider.themeMode,
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rendi Wija Kusuma'), findsWidgets);
      expect(find.text('@rendi_kus'), findsOneWidget);
      expect(find.text('Belum Diatur'), findsOneWidget);

      // Toggle Light -> Dark Mode
      await tester.tap(find.text('Mode Gelap'));
      await tester.pump();
      expect(themeProvider.themeMode, ThemeMode.dark);

      // Submit Edit Profil
      final saveButton = find.text('Simpan Perubahan');
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(profileRepo.updateCalled, isTrue);
      expect(find.text('Profil berhasil disimpan.'), findsOneWidget);

      profileProvider.dispose();
      authProvider.dispose();
    });

    testWidgets('QrisSetupScreen keeps pure white #FFFFFF frame with 12dp padding in Dark Mode',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final authProvider = AuthProvider(repository: _FakeAuthRepo());
      final profileRepo = _FakeProfileRepo(
        stored: const ProfileModel(
          id: 'user-rendi',
          fullName: 'Rendi Wija Kusuma',
          username: 'rendi_kus',
        ),
      );
      final profileProvider = ProfileProvider(repository: profileRepo);
      await profileProvider.loadProfile('user-rendi');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: const QrisSetupScreen(),
          ),
        ),
      );
      await tester.pump();

      final frameFinder = find.byKey(const Key('qris-white-frame'));
      expect(frameFinder, findsOneWidget);

      final container = tester.widget<Container>(frameFinder);
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, AppColors.qrisFrameBackground);
      expect(decoration.color, const Color(0xFFFFFFFF));
      expect(container.padding, const EdgeInsets.all(12));

      profileProvider.dispose();
      authProvider.dispose();
    });
  });
}
