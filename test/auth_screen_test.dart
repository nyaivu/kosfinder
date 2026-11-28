import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeKosDataSource implements KosRemoteDataSource {
  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async => [];

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async => null;

  @override
  Future<List<Map<String, dynamic>>> fetchOwnerKosList(String ownerId) async =>
      [];

  @override
  Future<Map<String, dynamic>> createKos(Map<String, dynamic> data) async =>
      data;

  @override
  Future<Map<String, dynamic>> updateKos(
          String id, Map<String, dynamic> data) async =>
      data;

  @override
  Future<void> deleteKos(String id) async {}
}

class _FakeAuthDataSource implements AuthRemoteDataSource {
  AuthUserInfo? storedUser;
  Object? errorToThrow;

  @override
  AuthUserInfo? get currentUser => storedUser;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    storedUser = AuthUserInfo(id: 'owner-1', email: email);
    return AuthResult(user: storedUser, hasSession: true);
  }

  @override
  Future<AuthResult> signUp({
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    storedUser = AuthUserInfo(id: 'owner-1', email: email);
    return AuthResult(user: storedUser, hasSession: true);
  }

  @override
  Future<void> signOut() async {
    storedUser = null;
  }
}

Widget _buildApp({
  required AuthProvider authProvider,
  required KosProvider kosProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
    ],
    child: const MaterialApp(home: KosListScreen()),
  );
}

void main() {
  late _FakeAuthDataSource authDataSource;
  late AuthProvider authProvider;
  late KosProvider kosProvider;

  setUp(() {
    authDataSource = _FakeAuthDataSource();
    authProvider = AuthProvider(
      repository: AuthRepository(dataSource: authDataSource),
    );
    kosProvider = KosProvider(
      repository: KosRepository(dataSource: _FakeKosDataSource()),
    );
  });

  testWidgets('US04-AC1: daftar, login, masuk OwnerKosListScreen, lalu logout',
      (tester) async {
    await tester.pumpWidget(
      _buildApp(authProvider: authProvider, kosProvider: kosProvider),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pemilik Kos'));
    await tester.pumpAndSettle();

    expect(find.text('Login Pemilik Kos'), findsOneWidget);

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Pemilik Kos'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'pemilik@kos.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata Sandi'),
      'secret123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Kelola Kos Saya'), findsOneWidget);
    expect(find.text('Masuk sebagai: pemilik@kos.id'), findsOneWidget);
    expect(authProvider.isLoggedIn, isTrue);

    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();

    expect(authProvider.isLoggedIn, isFalse);
    expect(find.text('KosFinder'), findsOneWidget);
  });

  testWidgets('US04-AC2: kredensial salah menampilkan error dan tetap di login',
      (tester) async {
    authDataSource.errorToThrow =
        const AuthException('Invalid login credentials');

    await tester.pumpWidget(
      _buildApp(authProvider: authProvider, kosProvider: kosProvider),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pemilik Kos'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'salah@kos.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata Sandi'),
      'wrongpass',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    expect(find.text('Login Pemilik Kos'), findsOneWidget);
    expect(authProvider.isLoggedIn, isFalse);
  });
}
