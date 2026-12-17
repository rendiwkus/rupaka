import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/theme_provider.dart';
import 'package:project_uas_pemrograman_mobile/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('RupakaApp renders and toggles light/dark theme', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final themeProvider = ThemeProvider(initialMode: ThemeMode.light);

    await tester.pumpWidget(RupakaApp(themeProvider: themeProvider));
    await tester.pump();

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.appTagline), findsOneWidget);

    await tester.tap(find.byTooltip('Ubah Tema'));
    await tester.pump();

    expect(themeProvider.themeMode, ThemeMode.dark);
  });
}
