import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Ringkasan identitas pengguna terautentikasi.
class AuthUserInfo {
  final String id;
  final String email;

  const AuthUserInfo({
    required this.id,
    required this.email,
  });
}

/// Hasil aksi autentikasi (daftar/login).
class AuthResult {
  final AuthUserInfo? user;
  final bool hasSession;

  const AuthResult({
    required this.user,
    required this.hasSession,
  });
}

/// Exception terstruktur untuk kegagalan autentikasi.
class AuthRepositoryException implements Exception {
  final String message;

  const AuthRepositoryException(this.message);

  @override
  String toString() => message;
}

/// Kontrak sumber data autentikasi agar mudah diuji tanpa server live.
abstract interface class AuthRemoteDataSource {
  AuthUserInfo? get currentUser;
  Future<AuthResult> signIn({required String email, required String password});
  Future<AuthResult> signUp({required String email, required String password});
  Future<void> signOut();
}

/// Implementasi autentikasi menggunakan Supabase Auth.
class SupabaseAuthDataSource implements AuthRemoteDataSource {
  final SupabaseClient _client;

  const SupabaseAuthDataSource(this._client);

  @override
  AuthUserInfo? get currentUser {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return AuthUserInfo(id: user.id, email: user.email ?? '');
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    return AuthResult(
      user: user == null
          ? null
          : AuthUserInfo(id: user.id, email: user.email ?? email),
      hasSession: response.session != null,
    );
  }

  @override
  Future<AuthResult> signUp({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
    );
    final user = response.user;
    return AuthResult(
      user: user == null
          ? null
          : AuthUserInfo(id: user.id, email: user.email ?? email),
      hasSession: response.session != null,
    );
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}

/// Repository autentikasi untuk Pemilik Kos.
class AuthRepository {
  final AuthRemoteDataSource _dataSource;

  AuthRepository({
    AuthRemoteDataSource? dataSource,
    SupabaseClient? client,
  }) : _dataSource = dataSource ??
            SupabaseAuthDataSource(client ?? Supabase.instance.client);

  /// Mengambil pengguna yang sedang login, atau `null` jika belum login.
  AuthUserInfo? get currentUser => _dataSource.currentUser;

  /// Masuk menggunakan [email] dan [password].
  Future<AuthUserInfo> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _dataSource.signIn(
        email: email.trim(),
        password: password,
      );
      if (result.user == null || !result.hasSession) {
        throw const AuthRepositoryException(
          'Login gagal. Periksa email dan kata sandi Anda.',
        );
      }
      return result.user!;
    } catch (error) {
      throw _mapError(error);
    }
  }

  /// Mendaftarkan akun Pemilik Kos baru dengan [email] dan [password].
  Future<AuthResult> signUp({
    required String email,
    required String password,
  }) async {
    try {
      return await _dataSource.signUp(
        email: email.trim(),
        password: password,
      );
    } catch (error) {
      throw _mapError(error);
    }
  }

  /// Keluar dari sesi Pemilik Kos saat ini.
  Future<void> signOut() async {
    try {
      await _dataSource.signOut();
    } catch (error) {
      throw _mapError(error);
    }
  }

  AuthRepositoryException _mapError(Object error) {
    if (error is AuthRepositoryException) {
      return error;
    }

    if (error is SocketException || error is TimeoutException) {
      return const AuthRepositoryException(
        'Koneksi gagal. Periksa internet Anda lalu coba lagi.',
      );
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        return const AuthRepositoryException('Email atau kata sandi salah.');
      }
      if (msg.contains('email not confirmed')) {
        return const AuthRepositoryException(
          'Email belum terverifikasi. Periksa kotak masuk Anda.',
        );
      }
      if (msg.contains('already registered')) {
        return const AuthRepositoryException('Email sudah terdaftar.');
      }
      if (msg.contains('password')) {
        return const AuthRepositoryException(
          'Kata sandi minimal 6 karakter.',
        );
      }
      return const AuthRepositoryException(
        'Autentikasi gagal. Periksa data Anda lalu coba lagi.',
      );
    }

    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('Failed host lookup') ||
        text.contains('ClientException') ||
        text.contains('Connection')) {
      return const AuthRepositoryException(
        'Koneksi gagal. Periksa internet Anda lalu coba lagi.',
      );
    }

    return const AuthRepositoryException(
      'Terjadi kesalahan saat memproses autentikasi.',
    );
  }
}
