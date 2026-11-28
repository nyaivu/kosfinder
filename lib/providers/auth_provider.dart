import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';

/// State management autentikasi Pemilik Kos.
class AuthProvider extends ChangeNotifier {
  AuthRepository? _repository;

  AuthProvider({AuthRepository? repository}) : _repository = repository {
    if (_repository != null) {
      _currentUser = _repository!.currentUser;
    }
  }

  AuthRepository get _repo => _repository ??= AuthRepository();

  AuthUserInfo? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  String? _infoMessage;

  AuthUserInfo? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;

  /// Menyinkronkan sesi aktif dari Supabase Auth.
  void syncSession() {
    _currentUser = _repo.currentUser;
    notifyListeners();
  }

  /// Menghapus pesan galat dan informasi yang sedang tampil.
  void clearMessages() {
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  /// Login Pemilik Kos dengan [email] dan [password].
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      _currentUser = await _repo.signIn(email: email, password: password);
      return true;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat login.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mendaftarkan akun baru Pemilik Kos. Mengembalikan `true` jika langsung login.
  Future<bool> signUp({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final result = await _repo.signUp(email: email, password: password);
      if (result.hasSession && result.user != null) {
        _currentUser = result.user;
        return true;
      }
      _infoMessage =
          'Pendaftaran berhasil. Silakan cek email verifikasi lalu login.';
      return false;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftar akun.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Keluar dari akun Pemilik Kos.
  Future<void> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await _repo.signOut();
      _currentUser = null;
    } on AuthRepositoryException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal logout. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
