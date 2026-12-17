import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/theme_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:project_uas_pemrograman_mobile/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('RupakaApp boots to WelcomeScreen when welcome not yet seen',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final themeProvider = ThemeProvider(initialMode: ThemeMode.light);
    final authProvider = AuthProvider();
    await authProvider.initialize();

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
        ),
        child: RupakaApp(
          themeProvider: themeProvider,
          authProvider: authProvider,
          skipWelcomeSplash: true,
        ),
      ),
    );
    await tester.pump();

    expect(find.text(AppConstants.appTagline), findsOneWidget);
    expect(find.text('Mulai Sekarang'), findsOneWidget);

    await tester.tap(find.text('Sudah punya akun? Masuk'));
    await tester.pump();

    expect(find.text('Selamat datang kembali'), findsOneWidget);

    authProvider.dispose();
  });
}
