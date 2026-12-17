import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:project_uas_pemrograman_mobile/core/theme/app_theme.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/screens/about_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('AboutScreen displays all 5 team members, NIMs, version & Undiksha in Dark Mode',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const AboutScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('Tentang Rupaka'), findsOneWidget);
    expect(find.text('v1.0.0'), findsOneWidget);
    expect(
      find.text('UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)'),
      findsOneWidget,
    );

    final members = [
      ('Rendi Wija Kusuma', '2415051045'),
      ('I Kadek Brilianta Prawira Arta', '2415052013'),
      ('Ni Komang Tri Lindyasari', '2415051017'),
      ('Gena Anggarani', '2415051038'),
      ('I Ketut Alit Junaedi Wardana', '2415051050'),
    ];

    for (final (name, nim) in members) {
      await tester.dragUntilVisible(
        find.text(name),
        find.byType(ListView),
        const Offset(0, -160),
      );
      expect(find.text(name), findsOneWidget);
      expect(find.text(nim), findsOneWidget);
    }
  });
}
