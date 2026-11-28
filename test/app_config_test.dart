import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/config/app_config.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/screens/about_screen.dart';

void main() {
  tearDown(() {
    dotenv.clean();
  });

  group('AppConfig', () {
    test('fromDotenv membaca nilai dari dotenv yang dimuat', () {
      dotenv.loadFromString(
        envString:
            'SUPABASE_URL=https://example.supabase.co\n'
            'SUPABASE_ANON_KEY=public-anon-key-example\n',
      );

      final config = AppConfig.fromDotenv();

      expect(config.supabaseUrl, 'https://example.supabase.co');
      expect(config.supabaseAnonKey, 'public-anon-key-example');
      expect(() => config.ensureValid(), returnsNormally);
    });

    test('fromDotenv melempar StateError jika dotenv belum dimuat', () {
      expect(() => AppConfig.fromDotenv(), throwsStateError);
    });

    test('melempar StateError jika SUPABASE_URL kosong', () {
      dotenv.loadFromString(
        envString:
            'SUPABASE_URL=   \n'
            'SUPABASE_ANON_KEY=public-anon-key-example\n',
      );

      final config = AppConfig.fromDotenv();

      expect(() => config.ensureValid(), throwsStateError);
    });

    test('melempar StateError jika SUPABASE_ANON_KEY kosong', () {
      dotenv.loadFromString(
        envString:
            'SUPABASE_URL=https://example.supabase.co\n'
            'SUPABASE_ANON_KEY=\n',
      );

      final config = AppConfig.fromDotenv();

      expect(() => config.ensureValid(), throwsStateError);
    });

    test('melempar StateError jika skema SUPABASE_URL tidak valid', () {
      const config = AppConfig(
        supabaseUrl: 'ftp://example.supabase.co',
        supabaseAnonKey: 'public-anon-key-example',
      );

      expect(() => config.ensureValid(), throwsStateError);
    });
  });

  group('AboutScreen dan MainApp', () {
    testWidgets('AboutScreen menampilkan NIM dan Nama pengembang', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: AboutScreen()),
      );

      expect(find.text('KosFinder'), findsOneWidget);
      expect(
        find.text('2455011013 - Marvello Adwitya Nyahu'),
        findsOneWidget,
      );
    });

    testWidgets('MainApp menampilkan pesan startupError dan navigasi About', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MainApp(startupError: 'Konfigurasi kosong'),
      );

      expect(find.text('Konfigurasi kosong'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.info_outline));
      await tester.pumpAndSettle();

      expect(
        find.text('2455011013 - Marvello Adwitya Nyahu'),
        findsOneWidget,
      );
    });
  });
}
