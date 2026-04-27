      import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

import "screens/health_check_screen.dart";
import "screens/login_screen.dart";
import "screens/reset_password_screen.dart";
import "screens/tabs_shell.dart";
import "state/app_state.dart";
import "theme/app_colors.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PranaGApp());
}

class PranaGApp extends StatefulWidget {
  const PranaGApp({super.key, this.appState});

  final AppState? appState;

  @override
  State<PranaGApp> createState() => _PranaGAppState();
}

class _PranaGAppState extends State<PranaGApp> {
  late final AppState _appState = widget.appState ?? AppState();
  late final bool _ownsAppState = widget.appState == null;
  late bool _isReady = _appState.isReady;
  late bool _isLoggedIn = _appState.isLoggedIn;
  late bool _isDarkMode = _appState.isDarkMode;
  late bool _isPasswordRecovery = _appState.isPasswordRecovery;

  @override
  void initState() {
    super.initState();
    _appState.addListener(_handleAppStateChanged);
  }

  @override
  void dispose() {
    _appState.removeListener(_handleAppStateChanged);
    if (_ownsAppState) {
      _appState.dispose();
    }
    super.dispose();
  }

  void _handleAppStateChanged() {
    final nextIsReady = _appState.isReady;
    final nextIsLoggedIn = _appState.isLoggedIn;
    final nextIsDarkMode = _appState.isDarkMode;
    final nextIsPasswordRecovery = _appState.isPasswordRecovery;
    if (_isReady == nextIsReady &&
        _isLoggedIn == nextIsLoggedIn &&
        _isDarkMode == nextIsDarkMode &&
        _isPasswordRecovery == nextIsPasswordRecovery) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _isReady = nextIsReady;
      _isLoggedIn = nextIsLoggedIn;
      _isDarkMode = nextIsDarkMode;
      _isPasswordRecovery = nextIsPasswordRecovery;
    });
  }

  String get _initialRoute {
    final route = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    return route == "/health-check" ? "/health-check" : "/";
  }

  Widget _rootForAuthState() {
    if (!_isReady) return const _BootstrapScreen();
    if (_isPasswordRecovery) {
      return ResetPasswordScreen(appState: _appState);
    }
    if (_isLoggedIn) {
      return TabsShell(appState: _appState);
    }
    return LoginScreen(appState: _appState);
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? "/";
    if (name == "/health-check") {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) {
          if (!_isReady) return const _BootstrapScreen();
          if (_isPasswordRecovery) {
            return ResetPasswordScreen(appState: _appState);
          }
          if (!_isLoggedIn) return LoginScreen(appState: _appState);
          return HealthCheckScreen(appState: _appState);
        },
      );
    }

    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => _rootForAuthState(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lightBase = ThemeData.light(useMaterial3: false);
    final darkBase = ThemeData.dark(useMaterial3: false);
    final lightTextTheme = GoogleFonts.poppinsTextTheme(lightBase.textTheme);
    final darkTextTheme = GoogleFonts.poppinsTextTheme(darkBase.textTheme);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "PranagAi",
      initialRoute: _initialRoute,
      onGenerateRoute: _onGenerateRoute,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: lightBase.copyWith(
        scaffoldBackgroundColor: AppColors.background,
        textTheme: lightTextTheme,
        colorScheme: lightBase.colorScheme.copyWith(
          primary: AppColors.primary,
          secondary: AppColors.accent,
          surface: AppColors.surface,
        ),
      ),
      darkTheme: darkBase.copyWith(
        scaffoldBackgroundColor: AppColors.backgroundDark,
        cardColor: AppColors.surfaceDark,
        textTheme: darkTextTheme,
        colorScheme: darkBase.colorScheme.copyWith(
          primary: AppColors.primaryLight,
          secondary: AppColors.accent,
          surface: AppColors.surfaceDark,
        ),
      ),
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        return Stack(
          fit: StackFit.expand,
          children: [
            content,
            IgnorePointer(
              child: ColoredBox(
                color: _isDarkMode
                    ? const Color(0xFF0B1220).withValues(alpha: 0.34)
                    : Colors.transparent,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BootstrapScreen extends StatelessWidget {
  const _BootstrapScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}
