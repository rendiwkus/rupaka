import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth_profile/presentation/providers/auth_provider.dart';
import '../../features/auth_profile/presentation/providers/profile_provider.dart';
import '../../features/auth_profile/presentation/screens/about_screen.dart';
import '../../features/auth_profile/presentation/screens/login_screen.dart';
import '../../features/auth_profile/presentation/screens/qris_setup_screen.dart';
import '../../features/auth_profile/presentation/screens/register_screen.dart';
import '../../features/auth_profile/presentation/screens/welcome_screen.dart';
import '../../features/auth_profile/presentation/widgets/rupaka_brand_mark.dart';
import '../../features/detail_checkout/presentation/screens/artwork_detail_screen.dart';
import '../../features/detail_checkout/presentation/screens/checkout_qris_screen.dart';
import '../../features/orders_collection/data/collection_repository.dart';
import '../../features/orders_collection/presentation/screens/license_certificate_screen.dart';
import '../../features/publish/presentation/screens/my_artworks_screen.dart';
import '../../models/artwork_model.dart';
import '../../models/order_model.dart';
import '../theme/app_colors.dart';
import '../widgets/rupaka_state_views.dart';
import 'main_shell_screen.dart';

/// Daftar nama route terpusat Rupaka untuk digunakan seluruh 5 modul.
abstract final class AppRoutes {
  static const String root = '/';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String artworkDetail = '/artwork-detail';
  static const String checkoutQris = '/checkout-qris';
  static const String myArtworks = '/my-artworks';
  static const String licenseCertificate = '/license-certificate';
  static const String qrisSetup = '/qris-setup';
  static const String about = '/about';
}

/// Router terpusat Rupaka dengan fallback placeholder ringan agar seluruh proyek
/// selalu dapat dikompilasi meski layar modul Anggota 2–5 belum di-merge.
abstract final class AppRouter {
  static bool _isOAuthCallbackRoute(String? routeName) {
    if (routeName == null || routeName.trim().isEmpty) return false;
    final trimmed = routeName.trim();
    if (trimmed.contains('login-callback')) return true;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    return uri.queryParameters.containsKey('code') ||
        uri.queryParameters.containsKey('access_token') ||
        uri.queryParameters.containsKey('refresh_token') ||
        uri.queryParameters.containsKey('error_description');
  }

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    if (_isOAuthCallbackRoute(settings.name)) {
      return MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.root),
        builder: (_) => const AppRootGate(skipWelcomeSplash: true),
      );
    }

    final normalizedName = Uri.tryParse(settings.name ?? '')?.path;
    final routeName = (normalizedName != null && normalizedName.isNotEmpty)
        ? normalizedName
        : settings.name;

    switch (routeName) {
      case AppRoutes.root:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const AppRootGate(),
        );
      case AppRoutes.welcome:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => WelcomeScreen(
            onStartPressed: () => Navigator.of(context)
                .pushReplacementNamed(AppRoutes.register),
            onLoginPressed: () =>
                Navigator.of(context).pushReplacementNamed(AppRoutes.login),
          ),
        );
      case AppRoutes.login:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => LoginScreen(
            onNavigateToRegister: () => Navigator.of(context)
                .pushReplacementNamed(AppRoutes.register),
          ),
        );
      case AppRoutes.register:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => RegisterScreen(
            onNavigateToLogin: () =>
                Navigator.of(context).pushReplacementNamed(AppRoutes.login),
          ),
        );
      case AppRoutes.home:
        final tabIndex = settings.arguments is int ? settings.arguments as int : 0;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => MainShellScreen(initialIndex: tabIndex),
        );
      case AppRoutes.artworkDetail:
        final rawArg = settings.arguments;
        final artworkId = rawArg is ArtworkModel
            ? rawArg.id
            : rawArg?.toString().trim() ?? '';
        if (artworkId.isEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _PendingRouteScreen(
              title: 'Detail Karya',
              description: 'ID karya tidak ditemukan untuk ditampilkan.',
              icon: Icons.palette_outlined,
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ArtworkDetailScreen(artworkId: artworkId),
        );
      case AppRoutes.checkoutQris:
        final args = settings.arguments;
        ArtworkModel? artwork;
        String? qrisSignedUrl;
        if (args is ArtworkModel) {
          artwork = args;
        } else if (args is Map<String, dynamic> &&
            args['artwork'] is ArtworkModel) {
          artwork = args['artwork'] as ArtworkModel;
          qrisSignedUrl = args['qrisSignedUrl'] as String?;
        }
        if (artwork == null) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _PendingRouteScreen(
              title: 'Checkout QRIS',
              description: 'Data karya tidak tersedia untuk melanjutkan pembayaran.',
              icon: Icons.qr_code_2_rounded,
            ),
          );
        }
        return MaterialPageRoute<OrderModel>(
          settings: settings,
          builder: (_) => CheckoutQrisScreen(
            artwork: artwork!,
            qrisSignedUrl: qrisSignedUrl,
          ),
        );
      case AppRoutes.myArtworks:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const MyArtworksScreen(),
        );
      case AppRoutes.licenseCertificate:
        final args = settings.arguments;
        if (args is OfflineCertificate) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => LicenseCertificateScreen(certificate: args),
          );
        }
        if (args is OrderModel) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => LicenseCertificateScreen.fromOrder(args),
          );
        }
        if (args is Map<String, dynamic>) {
          final cert = args['certificate'] as OfflineCertificate?;
          final order = args['order'] as OrderModel?;
          final orderId = args['orderId']?.toString();
          final isOffline = args['isOffline'] == true;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => order != null
                ? LicenseCertificateScreen.fromOrder(
                    order,
                    isOffline: isOffline,
                  )
                : LicenseCertificateScreen(
                    certificate: cert,
                    orderId: orderId,
                    isOffline: isOffline,
                  ),
          );
        }
        final orderId = args?.toString().trim();
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => LicenseCertificateScreen(orderId: orderId),
        );
      case AppRoutes.qrisSetup:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const QrisSetupScreen(),
        );
      case AppRoutes.about:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const AboutScreen(),
        );
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const _PendingRouteScreen(
            title: 'Halaman Tidak Ditemukan',
            description: 'Rute yang diminta tidak tersedia di aplikasi Rupaka.',
            icon: Icons.explore_off_outlined,
          ),
        );
    }
  }

  /// Helper navigasi cepat bagi Anggota 2 (Explore) menuju detail karya Anggota 4.
  static Future<void> openArtworkDetail(
    BuildContext context,
    String artworkId,
  ) {
    return Navigator.of(context).pushNamed(
      AppRoutes.artworkDetail,
      arguments: artworkId,
    );
  }
}

/// Gerbang awal aplikasi: cek sesi autentikasi & flag `rupaka_welcome_seen_v1`.
/// - Sudah login -> [MainShellScreen]
/// - Belum lihat Welcome -> [WelcomeScreen]
/// - Sudah lihat Welcome & belum login -> [LoginScreen] / [RegisterScreen]
class AppRootGate extends StatefulWidget {
  const AppRootGate({
    super.key,
    this.skipWelcomeSplash = false,
  });

  final bool skipWelcomeSplash;

  @override
  State<AppRootGate> createState() => _AppRootGateState();
}

class _AppRootGateState extends State<AppRootGate> {
  bool _preferRegister = false;
  bool _wasAuthenticated = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final colors = context.rupakaColors;

    if (_wasAuthenticated && !auth.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ProfileProvider?>()?.clearState();
      });
    }
    _wasAuthenticated = auth.isAuthenticated;

    if (auth.isInitializing) {
      return Scaffold(
        backgroundColor: colors.background,
        body: const Center(
          child: RupakaBrandMark(iconSize: 44, wordmarkSize: 26),
        ),
      );
    }

    if (auth.isAuthenticated) {
      return MainShellScreen(key: ValueKey<String?>(auth.currentUser?.id));
    }

    if (!auth.hasSeenWelcome) {
      return WelcomeScreen(
        skipSplash: widget.skipWelcomeSplash,
        onStartPressed: () => setState(() => _preferRegister = true),
        onLoginPressed: () => setState(() => _preferRegister = false),
      );
    }

    if (_preferRegister) {
      return RegisterScreen(
        onNavigateToLogin: () => setState(() => _preferRegister = false),
      );
    }

    return LoginScreen(
      onNavigateToRegister: () => setState(() => _preferRegister = true),
    );
  }
}

class _PendingRouteScreen extends StatelessWidget {
  const _PendingRouteScreen({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: RupakaEmptyState(
        icon: icon,
        title: title,
        description: description,
      ),
    );
  }
}
