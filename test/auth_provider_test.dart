import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthDataSource implements AuthRemoteDataSource {
  AuthUserInfo? storedUser;
  bool signUpStartsSession = true;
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
    final user = AuthUserInfo(id: 'owner-1', email: email);
    if (signUpStartsSession) {
      storedUser = user;
    }
    return AuthResult(user: user, hasSession: signUpStartsSession);
  }

  @override
  Future<void> signOut() async {
    if (errorToThrow != null) throw errorToThrow!;
    storedUser = null;
  }
}

void main() {
  late _FakeAuthDataSource dataSource;
  late AuthProvider provider;

  setUp(() {
    dataSource = _FakeAuthDataSource();
    provider = AuthProvider(
      repository: AuthRepository(dataSource: dataSource),
    );
  });

  test('US04-AC1: daftar akun dan login sukses memperbarui sesi aktif',
      () async {
    final registered = await provider.signUp(
      email: 'pemilik@kos.id',
      password: 'password123',
    );

    expect(registered, isTrue);
    expect(provider.isLoggedIn, isTrue);
    expect(provider.currentUser?.email, 'pemilik@kos.id');

    await provider.signOut();
    expect(provider.isLoggedIn, isFalse);

    final loggedIn = await provider.signIn(
      email: 'pemilik@kos.id',
      password: 'password123',
    );
    expect(loggedIn, isTrue);
    expect(provider.isLoggedIn, isTrue);
    expect(provider.errorMessage, isNull);
  });

  test('daftar akun tanpa sesi langsung menampilkan pesan verifikasi email',
      () async {
    dataSource.signUpStartsSession = false;

    final loggedIn = await provider.signUp(
      email: 'baru@kos.id',
      password: 'password123',
    );

    expect(loggedIn, isFalse);
    expect(provider.isLoggedIn, isFalse);
    expect(provider.infoMessage, contains('verifikasi'));
  });

  test('US04-AC2: kredensial salah menampilkan pesan kesalahan', () async {
    dataSource.errorToThrow =
        const AuthException('Invalid login credentials');

    final ok = await provider.signIn(
      email: 'salah@kos.id',
      password: 'wrong',
    );

    expect(ok, isFalse);
    expect(provider.isLoggedIn, isFalse);
    expect(provider.errorMessage, 'Email atau kata sandi salah.');
  });

  test('US04-AC2: koneksi gagal saat login memetakan pesan luring', () async {
    dataSource.errorToThrow = const SocketException('Offline');

    final ok = await provider.signIn(
      email: 'pemilik@kos.id',
      password: 'password123',
    );

    expect(ok, isFalse);
    expect(provider.errorMessage, contains('Koneksi gagal'));
  });
}
