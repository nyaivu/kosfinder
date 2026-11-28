import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'providers/auth_provider.dart';
import 'providers/kos_provider.dart';
import 'screens/about_screen.dart';
import 'screens/kos_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? startupError;

  try {
    await dotenv.load(fileName: '.env');
    final config = AppConfig.fromDotenv();
    config.ensureValid();
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
    );
  } catch (error) {
    startupError = error.toString();
  }

  runApp(MainApp(startupError: startupError));
}

/// Root aplikasi KosFinder.
class MainApp extends StatelessWidget {
  final String? startupError;
  final KosProvider? kosProvider;
  final AuthProvider? authProvider;

  const MainApp({
    super.key,
    this.startupError,
    this.kosProvider,
    this.authProvider,
  });

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'KosFinder',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: startupError != null
          ? _StartupErrorScreen(message: startupError!)
          : const KosListScreen(),
    );

    if (startupError != null) {
      return app;
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<KosProvider>(
          create: (_) => kosProvider ?? KosProvider(),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => authProvider ?? (AuthProvider()..syncSession()),
        ),
      ],
      child: app,
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  final String message;

  const _StartupErrorScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Tentang Aplikasi',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
