import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/config/supabase_config.dart';
import 'core/constants/app_constants.dart';
import 'core/services/local_notification_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themeProvider = ThemeProvider();
  await Future.wait([
    themeProvider.loadThemeMode(),
    SupabaseConfig.initialize(),
    LocalNotificationService.instance.init(),
  ]);

  runApp(RupakaApp(themeProvider: themeProvider));
}

class RupakaApp extends StatelessWidget {
  const RupakaApp({super.key, this.themeProvider});

  final ThemeProvider? themeProvider;

  @override
  Widget build(BuildContext context) {
    final provider = themeProvider ?? ThemeProvider();
    return ChangeNotifierProvider<ThemeProvider>.value(
      value: provider,
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: theme.themeMode,
            home: const _FoundationStatusScreen(),
          );
        },
      ),
    );
  }
}

class _FoundationStatusScreen extends StatelessWidget {
  const _FoundationStatusScreen();

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final theme = context.watch<ThemeProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Ubah Tema',
            onPressed: () => theme.toggleTheme(
              currentBrightness: Theme.of(context).brightness,
            ),
            icon: Icon(
              theme.isDarkActive(context)
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppConstants.appTagline, style: textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      AppConstants.appSubtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'v${AppConstants.appVersion}',
                      style: AppTheme.monoStyle(
                        context,
                        fontSize: 13,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
