import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/config/supabase_config.dart';
import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/services/local_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth_profile/presentation/providers/auth_provider.dart';
import 'features/auth_profile/presentation/providers/profile_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themeProvider = ThemeProvider();
  await Future.wait([
    themeProvider.loadThemeMode(),
    SupabaseConfig.initialize(),
    LocalNotificationService.instance.init(),
  ]);

  final authProvider = AuthProvider();
  await authProvider.initialize();

  runApp(
    RupakaApp(
      themeProvider: themeProvider,
      authProvider: authProvider,
    ),
  );
}

class RupakaApp extends StatelessWidget {
  const RupakaApp({
    super.key,
    this.themeProvider,
    this.authProvider,
    this.profileProvider,
    this.skipWelcomeSplash = false,
  });

  final ThemeProvider? themeProvider;
  final AuthProvider? authProvider;
  final ProfileProvider? profileProvider;
  final bool skipWelcomeSplash;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (themeProvider != null)
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider!)
        else
          ChangeNotifierProvider<ThemeProvider>(
            create: (_) => ThemeProvider()..loadThemeMode(),
          ),
        if (authProvider != null)
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider!)
        else
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider()..initialize(),
          ),
        if (profileProvider != null)
          ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider!)
        else
          ChangeNotifierProvider<ProfileProvider>(
            create: (_) => ProfileProvider(),
          ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: theme.themeMode,
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: AppRootGate(skipWelcomeSplash: skipWelcomeSplash),
          );
        },
      ),
    );
  }
}
