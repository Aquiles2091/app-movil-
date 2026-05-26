import 'package:flutter/material.dart';

import 'repositories/albaran_repository.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AlbaranPaquetesApp());
}

class AlbaranPaquetesApp extends StatefulWidget {
  const AlbaranPaquetesApp({super.key});

  @override
  State<AlbaranPaquetesApp> createState() => _AlbaranPaquetesAppState();
}

class _AlbaranPaquetesAppState extends State<AlbaranPaquetesApp> {
  final _authService = AuthService();
  final _repository = AlbaranRepository();

  @override
  void initState() {
    super.initState();
    _authService.init();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Albarán Paquetes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
        ),
      ),
      home: ListenableBuilder(
        listenable: _authService,
        builder: (context, _) {
          if (!_authService.inicializado) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (_authService.isLoggedIn) {
            return HomeScreen(
              repository: _repository,
              authService: _authService,
            );
          }
          return LoginScreen(authService: _authService);
        },
      ),
    );
  }
}
