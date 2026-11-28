import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// State management untuk daftar, pencarian, filter, dan detail kos.
class KosProvider extends ChangeNotifier {
  static const List<String> defaultFacilities = [
    'AC',
    'Wi-Fi',
    'Kamar Mandi Dalam',
    'Parkir',
  ];

  KosRepository? _repository;

  KosProvider({KosRepository? repository}) : _repository = repository;

  KosRepository get _repo => _repository ??= KosRepository();

  List<Kos> _kosList = const [];
  bool _isLoading = false;
  String? _errorMessage;

  String _searchQuery = '';
  int? _maxPrice;
  Set<String> _selectedFacilities = {};

  Kos? _selectedKos;
  bool _isDetailLoading = false;
  String? _detailErrorMessage;

  List<Kos> _ownerKosList = const [];
  bool _isOwnerLoading = false;
  String? _ownerErrorMessage;
  bool _isCrudLoading = false;
  String? _crudErrorMessage;

  List<Kos> get kosList => List.unmodifiable(_kosList);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  int? get maxPrice => _maxPrice;
  Set<String> get selectedFacilities => Set.unmodifiable(_selectedFacilities);
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _maxPrice != null ||
      _selectedFacilities.isNotEmpty;

  Kos? get selectedKos => _selectedKos;
  bool get isDetailLoading => _isDetailLoading;
  String? get detailErrorMessage => _detailErrorMessage;

  List<Kos> get ownerKosList => List.unmodifiable(_ownerKosList);
  bool get isOwnerLoading => _isOwnerLoading;
  String? get ownerErrorMessage => _ownerErrorMessage;
  String? get crudErrorMessage => _crudErrorMessage;
  bool get isCrudLoading => _isCrudLoading;

  /// Memuat daftar kos publik sesuai kata kunci dan filter yang aktif.
  Future<void> loadKosList() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _kosList = await _repo.fetchKosList(
        query: _searchQuery,
        maxPrice: _maxPrice,
        facilities: _selectedFacilities.toList(),
      );
    } on KosRepositoryException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat daftar kos.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menerapkan kriteria pencarian dan filter lalu memuat ulang daftar kos.
  Future<void> applyFilters({
    String? query,
    int? maxPrice,
    bool clearMaxPrice = false,
    Set<String>? facilities,
  }) async {
    if (query != null) {
      _searchQuery = query;
    }
    if (clearMaxPrice) {
      _maxPrice = null;
    } else if (maxPrice != null) {
      _maxPrice = maxPrice;
    }
    if (facilities != null) {
      _selectedFacilities = Set<String>.from(facilities);
    }
    await loadKosList();
  }

  /// Menghapus seluruh kriteria pencarian dan filter lalu memuat ulang daftar.
  Future<void> resetFilters() async {
    _searchQuery = '';
    _maxPrice = null;
    _selectedFacilities = {};
    await loadKosList();
  }

  /// Memuat detail satu kos berdasarkan [id].
  Future<void> loadKosDetail(String id) async {
    _isDetailLoading = true;
    _detailErrorMessage = null;
    notifyListeners();

    try {
      _selectedKos = await _repo.fetchKosDetail(id);
    } on KosRepositoryException catch (error) {
      _detailErrorMessage = error.message;
    } catch (_) {
      _detailErrorMessage = 'Terjadi kesalahan saat memuat detail kos.';
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }

  // ── Operasi CRUD Pemilik Kos ──────────────────────────────────────────────

  /// Memuat daftar kos milik [ownerId].
  Future<void> loadOwnerKosList(String ownerId) async {
    _isOwnerLoading = true;
    _ownerErrorMessage = null;
    notifyListeners();

    try {
      _ownerKosList = await _repo.fetchOwnerKosList(ownerId);
    } on KosRepositoryException catch (error) {
      _ownerErrorMessage = error.message;
    } catch (_) {
      _ownerErrorMessage = 'Gagal memuat daftar kos Anda.';
    } finally {
      _isOwnerLoading = false;
      notifyListeners();
    }
  }

  /// Menambahkan kos baru. Mengembalikan `true` jika berhasil.
  Future<bool> createKos(Map<String, dynamic> data) async {
    _isCrudLoading = true;
    _crudErrorMessage = null;
    notifyListeners();

    try {
      final kos = await _repo.createKos(data);
      _ownerKosList = [kos, ..._ownerKosList];
      return true;
    } on KosRepositoryException catch (error) {
      _crudErrorMessage = error.message;
      return false;
    } catch (_) {
      _crudErrorMessage = 'Gagal menyimpan kos. Silakan coba lagi.';
      return false;
    } finally {
      _isCrudLoading = false;
      notifyListeners();
    }
  }

  /// Memperbarui data kos [id]. Mengembalikan `true` jika berhasil.
  Future<bool> updateKos(String id, Map<String, dynamic> data) async {
    _isCrudLoading = true;
    _crudErrorMessage = null;
    notifyListeners();

    try {
      final updated = await _repo.updateKos(id, data);
      _ownerKosList =
          _ownerKosList.map((kos) => kos.id == id ? updated : kos).toList();
      _kosList = _kosList.map((kos) => kos.id == id ? updated : kos).toList();
      if (_selectedKos?.id == id) {
        _selectedKos = updated;
      }
      return true;
    } on KosAccessDeniedException catch (error) {
      _crudErrorMessage = error.message;
      return false;
    } on KosRepositoryException catch (error) {
      _crudErrorMessage = error.message;
      return false;
    } catch (_) {
      _crudErrorMessage = 'Gagal memperbarui kos. Silakan coba lagi.';
      return false;
    } finally {
      _isCrudLoading = false;
      notifyListeners();
    }
  }

  /// Mengubah cepat status ketersediaan kamar kos (Tersedia/Penuh).
  Future<bool> toggleKosAvailability(Kos kos) {
    return updateKos(kos.id, {'is_available': !kos.isAvailable});
  }

  /// Menghapus kos [id]. Mengembalikan `true` jika berhasil.
  Future<bool> deleteKos(String id) async {
    _isCrudLoading = true;
    _crudErrorMessage = null;
    notifyListeners();

    try {
      await _repo.deleteKos(id);
      _ownerKosList = _ownerKosList.where((kos) => kos.id != id).toList();
      return true;
    } on KosAccessDeniedException catch (error) {
      _crudErrorMessage = error.message;
      return false;
    } on KosRepositoryException catch (error) {
      _crudErrorMessage = error.message;
      return false;
    } catch (_) {
      _crudErrorMessage = 'Gagal menghapus kos. Silakan coba lagi.';
      return false;
    } finally {
      _isCrudLoading = false;
      notifyListeners();
    }
  }

  /// Menghapus pesan error CRUD.
  void clearCrudError() {
    _crudErrorMessage = null;
    notifyListeners();
  }
}
