import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'config/school_config.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'services/firebase_bootstrap_service.dart';
import 'services/repository_service.dart';
import 'theme/app_theme.dart';
import 'widgets/school_logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Dual-mode bootstrap: live Firebase when configured, local Setup/Demo otherwise.
  await FirebaseBootstrapService.initialize();

  final authService = AuthService();
  await authService.restoreSession();

  runApp(
    ChadalawadaParentConnectApp(authService: authService),
  );
}

class ChadalawadaParentConnectApp extends StatelessWidget {
  const ChadalawadaParentConnectApp({
    super.key,
    required this.authService,
  });

  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: authService),
        ChangeNotifierProvider<RepositoryService>(
          create: (_) => RepositoryService(),
        ),
      ],
      child: MaterialApp(
        title: SchoolConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    if (!auth.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SchoolLogo(size: 84),
              SizedBox(height: 16),
              CircularProgressIndicator(color: AppTheme.navy),
            ],
          ),
        ),
      );
    }

    if (!auth.isAuthenticated) {
      return const LoginScreen();
    }

    return const MainShell();
  }
}
