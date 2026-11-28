import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'screens/about_screen.dart';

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

  const MainApp({super.key, this.startupError});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KosFinder',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: _KosFinderShell(
        body: startupError != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    startupError!,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : const Center(
                child: Text('KosFinder siap digunakan.'),
              ),
      ),
    );
  }
}

class _KosFinderShell extends StatelessWidget {
  final Widget body;

  const _KosFinderShell({required this.body});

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
      body: body,
    );
  }
}
