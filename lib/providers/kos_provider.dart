import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// State management untuk daftar dan detail kos.
class KosProvider extends ChangeNotifier {
  KosRepository? _repository;

  KosProvider({KosRepository? repository}) : _repository = repository;

  KosRepository get _repo => _repository ??= KosRepository();

  List<Kos> _kosList = const [];
  bool _isLoading = false;
  String? _errorMessage;

  Kos? _selectedKos;
  bool _isDetailLoading = false;
  String? _detailErrorMessage;

  List<Kos> get kosList => List.unmodifiable(_kosList);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Kos? get selectedKos => _selectedKos;
  bool get isDetailLoading => _isDetailLoading;
  String? get detailErrorMessage => _detailErrorMessage;

  /// Memuat daftar kos publik dari repository.
  Future<void> loadKosList() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _kosList = await _repo.fetchKosList();
    } on KosRepositoryException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat daftar kos.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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
