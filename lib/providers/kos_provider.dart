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
}
