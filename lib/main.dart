import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/account_state.dart';
import 'providers/app_state.dart';
import 'providers/audio_state.dart';
import 'providers/cast_state.dart';
import 'providers/downloads_state.dart';
import 'providers/locale_state.dart';
import 'providers/theme_state.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const WaveFlixApp());
}

class WaveFlixApp extends StatelessWidget {
  const WaveFlixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()..init()),
        ChangeNotifierProvider(create: (_) => AccountState()..init()),
        ChangeNotifierProvider(create: (_) => DownloadsState()..init()),
        ChangeNotifierProvider(create: (_) => CastState()),
        ChangeNotifierProvider(create: (_) => ThemeState()..init()),
        ChangeNotifierProvider(create: (_) => LocaleState()..init()),
        ChangeNotifierProvider(create: (_) => AudioState()),
      ],
      child: Builder(
        builder: (context) {
          final themeState = context.watch<ThemeState>();
          return MaterialApp(
            title: 'WaveFlix',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeState.themeMode,
            home: const SplashScreen(nextScreen: _AuthGate()),
          );
        },
      ),
    );
  }
}

/// Barrière d'authentification obligatoire :
/// Onboarding -> Inscription / Connexion -> HomeShell.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _onboardingCompleted = false;

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountState>();

    if (!account.initialized) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: AppTheme.primaryRed,
                strokeWidth: 2.5,
              ),
              SizedBox(height: 16),
              Text(
                'Chargement de votre espace...',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (account.isSignedIn) {
      return const HomeShell();
    }

    if (!_onboardingCompleted) {
      return OnboardingScreen(
        onFinished: () => setState(() => _onboardingCompleted = true),
      );
    }

    return const AuthScreen(initialSignUp: true);
  }
}
