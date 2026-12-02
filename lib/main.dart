import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'providers/cart_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/menu_provider.dart';
import 'providers/nav_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/main_shell.dart';
import 'services/api_service.dart';
import 'services/cart_storage.dart';

/// The FoodChow server does not send its full certificate chain, so some
/// phones reject it (CERTIFICATE_VERIFY_FAILED) even though Chrome accepts it.
/// Trust is relaxed ONLY for FoodChow's own host names; every other site is
/// still fully verified.
class _FoodChowHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.badCertificateCallback = (cert, host, port) =>
    host == 'foodchow.com' || host.endsWith('.foodchow.com');
    return client;
  }
}

Future<void> main() async {
  HttpOverrides.global = _FoodChowHttpOverrides();
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final api = ApiService();
  final themeProvider = ThemeProvider();
  await themeProvider.load(); // so the first frame already has the right theme

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiService>.value(value: api),
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => NavProvider()),
        ChangeNotifierProvider(create: (_) => MenuProvider(api)..load()),
        ChangeNotifierProvider(create: (_) => CartProvider(CartStorage())..load()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()..load()),
      ],
      child: const FoodChowApp(),
    ),
  );
}

class FoodChowApp extends StatefulWidget {
  const FoodChowApp({super.key});

  @override
  State<FoodChowApp> createState() => _FoodChowAppState();
}

class _FoodChowAppState extends State<FoodChowApp>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  bool? _wasDark;
  Color _oldBg = AppColors.bg;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fade.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (mounted) setState(() {}); // follow the phone when mode == system
  }

  bool _resolveDark(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.dark:
        return true;
      case AppThemeMode.light:
        return false;
      case AppThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeProvider>().mode;
    final dark = _resolveDark(mode);

    if (_wasDark != null && _wasDark != dark) {
      _oldBg = AppColors.bg; // colour of the theme we are leaving
      _fade.forward(from: 0);
    }
    _wasDark = dark;
    AppColors.dark = dark;

    // Keying the whole MaterialApp by brightness remounts the UI so every
    // widget picks up the new palette; the old background is faded out on
    // top for a soft switch.
    final overlay = _oldBg;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
        dark ? Brightness.light : Brightness.dark,
      ),
      child: Stack(
        textDirection: TextDirection.ltr,
        children: [
          Positioned.fill(
            child: KeyedSubtree(
              key: ValueKey(dark),
              child: MaterialApp(
                title: RestaurantInfo.name,
                debugShowCheckedModeBanner: false,
                theme: buildAppTheme(dark),
                home: const MainShell(),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _fade,
                builder: (_, __) => Opacity(
                  opacity: 1 - Curves.easeOut.transform(_fade.value),
                  child: ColoredBox(color: overlay),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}