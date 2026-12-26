import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/account_state.dart';
import 'providers/app_state.dart';
import 'providers/downloads_state.dart';
import 'screens/home_shell.dart';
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
      ],
      child: MaterialApp(
        title: 'WaveFlix',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const SplashScreen(nextScreen: HomeShell()),
      ),
    );
  }
}
