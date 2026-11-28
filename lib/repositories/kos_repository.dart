import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';

/// Exception terstruktur untuk kegagalan akses data kos.
class KosRepositoryException implements Exception {
  final String message;

  const KosRepositoryException(this.message);

  @override
  String toString() => message;
}

/// Exception khusus penolakan RLS (misalnya UPDATE/DELETE milik orang lain).
class KosAccessDeniedException extends KosRepositoryException {
  const KosAccessDeniedException()
      : super('Akses ditolak. Anda hanya dapat mengelola kos milik Anda.');
}

/// Kontrak sumber data jarak jauh untuk tabel `kos` agar mudah diuji.
abstract interface class KosRemoteDataSource {
  Future<List<Map<String, dynamic>>> fetchKosList();
  Future<Map<String, dynamic>?> fetchKosDetail(String id);
  Future<List<Map<String, dynamic>>> fetchOwnerKosList(String ownerId);
  Future<Map<String, dynamic>> createKos(Map<String, dynamic> data);
  Future<Map<String, dynamic>> updateKos(
      String id, Map<String, dynamic> data);
  Future<void> deleteKos(String id);
}

/// Kontrak tambahan untuk sumber data yang mendukung query pencarian & filter.
abstract interface class SearchableKosRemoteDataSource
    implements KosRemoteDataSource {
  Future<List<Map<String, dynamic>>> searchKos({
    String? query,
    int? maxPrice,
    List<String> facilities = const [],
  });
}
/// Implementasi sumber data `kos` menggunakan Supabase client.
class SupabaseKosDataSource implements SearchableKosRemoteDataSource {
  final SupabaseClient _client;

  const SupabaseKosDataSource(this._client);

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() => searchKos();

  @override
  Future<List<Map<String, dynamic>>> fetchOwnerKosList(String ownerId) async {
    final rows = await _client
        .from('kos')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);
    return rows
        .map<Map<String, dynamic>>((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  @override
  Future<Map<String, dynamic>> createKos(Map<String, dynamic> data) async {
    final rows = await _client.from('kos').insert(data).select();
    return Map<String, dynamic>.from(rows.first);
  }

  @override
  Future<Map<String, dynamic>> updateKos(
      String id, Map<String, dynamic> data) async {
    final rows = await _client
        .from('kos')
        .update(data)
        .eq('id', id)
        .select();
    if (rows.isEmpty) {
      throw const KosAccessDeniedException();
    }
    return Map<String, dynamic>.from(rows.first);
  }

  @override
  Future<void> deleteKos(String id) async {
    await _client.from('kos').delete().eq('id', id);
  }

  @override
  Future<List<Map<String, dynamic>>> searchKos({
    String? query,
    int? maxPrice,
    List<String> facilities = const [],
  }) async {
    var queryBuilder = _client.from('kos').select();

    final trimmedQuery = query?.trim() ?? '';
    if (trimmedQuery.isNotEmpty) {
      final safeTerm = trimmedQuery.replaceAll(RegExp(r'[(),]'), ' ').trim();
      if (safeTerm.isNotEmpty) {
        queryBuilder = queryBuilder.or(
          'name.ilike.%$safeTerm%,area.ilike.%$safeTerm%',
        );
      }
    }

    if (maxPrice != null) {
      queryBuilder = queryBuilder.lte('monthly_price', maxPrice);
    }

    if (facilities.isNotEmpty) {
      queryBuilder = queryBuilder.contains('facilities', facilities);
    }

    final rows = await queryBuilder.order('created_at', ascending: false);

    return rows
        .map<Map<String, dynamic>>(
          (row) => Map<String, dynamic>.from(row),
        )
        .toList();
  }

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async {
    final row =
        await _client.from('kos').select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return Map<String, dynamic>.from(row);
  }
}

/// Repository untuk mengambil data daftar dan detail kos dari Supabase.
class KosRepository {
  final KosRemoteDataSource _dataSource;

  KosRepository({
    KosRemoteDataSource? dataSource,
    SupabaseClient? client,
  }) : _dataSource = dataSource ??
            SupabaseKosDataSource(client ?? Supabase.instance.client);

  /// Mengambil daftar kos dari server dengan pencarian dan filter opsional.
  Future<List<Kos>> fetchKosList({
    String? query,
    int? maxPrice,
    List<String> facilities = const [],
  }) async {
    try {
      final trimmedQuery = query?.trim();
      final normalizedQuery =
          (trimmedQuery == null || trimmedQuery.isEmpty) ? null : trimmedQuery;
      final normalizedFacilities = facilities
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();

      final dataSource = _dataSource;
      final rows = dataSource is SearchableKosRemoteDataSource
          ? await dataSource.searchKos(
              query: normalizedQuery,
              maxPrice: maxPrice,
              facilities: normalizedFacilities,
            )
          : await dataSource.fetchKosList();

      final list = rows.map(Kos.fromJson).toList();
      if (dataSource is SearchableKosRemoteDataSource) {
        return list;
      }

      return _filterInMemory(
        list,
        query: normalizedQuery,
        maxPrice: maxPrice,
        facilities: normalizedFacilities,
      );
    } catch (error) {
      throw _mapError(error);
    }
  }

  List<Kos> _filterInMemory(
    List<Kos> items, {
    String? query,
    int? maxPrice,
    List<String> facilities = const [],
  }) {
    final lowerQuery = query?.toLowerCase();
    return items.where((kos) {
      if (lowerQuery != null &&
          !kos.name.toLowerCase().contains(lowerQuery) &&
          !kos.area.toLowerCase().contains(lowerQuery)) {
        return false;
      }
      if (maxPrice != null && kos.monthlyPrice > maxPrice) {
        return false;
      }
      if (facilities.isNotEmpty &&
          !facilities.every((f) => kos.facilities.contains(f))) {
        return false;
      }
      return true;
    }).toList();
  }

  /// Mengambil rincian satu kos berdasarkan [id].
  Future<Kos> fetchKosDetail(String id) async {
    try {
      final row = await _dataSource.fetchKosDetail(id);
      if (row == null) {
        throw const KosRepositoryException('Data kos tidak ditemukan.');
      }
      return Kos.fromJson(row);
    } catch (error) {
      throw _mapError(error);
    }
  }

  /// Mengambil daftar kos milik [ownerId].
  Future<List<Kos>> fetchOwnerKosList(String ownerId) async {
    try {
      final rows = await _dataSource.fetchOwnerKosList(ownerId);
      return rows.map(Kos.fromJson).toList();
    } catch (error) {
      throw _mapError(error);
    }
  }

  /// Menyimpan kos baru; [ownerId] disisipkan otomatis ke [data].
  Future<Kos> createKos(Map<String, dynamic> data) async {
    try {
      final row = await _dataSource.createKos(data);
      return Kos.fromJson(row);
    } catch (error) {
      throw _mapError(error);
    }
  }

  /// Memperbarui data kos [id] dengan nilai pada [data].
  /// Melempar [KosAccessDeniedException] jika bukan pemiliknya.
  Future<Kos> updateKos(String id, Map<String, dynamic> data) async {
    try {
      final row = await _dataSource.updateKos(id, data);
      return Kos.fromJson(row);
    } catch (error) {
      throw _mapError(error);
    }
  }

  /// Menghapus kos [id] milik pengguna yang sedang login.
  Future<void> deleteKos(String id) async {
    try {
      await _dataSource.deleteKos(id);
    } catch (error) {
      throw _mapError(error);
    }
  }

  KosRepositoryException _mapError(Object error) {
    if (error is KosRepositoryException) {
      return error;
    }

    if (error is SocketException || error is TimeoutException) {
      return const KosRepositoryException(
        'Koneksi gagal. Periksa internet Anda lalu coba lagi.',
      );
    }

    if (error is PostgrestException) {
      if (error.code == '42501') {
        return const KosAccessDeniedException();
      }
      return const KosRepositoryException(
        'Gagal memuat data kos dari server. Silakan coba lagi.',
      );
    }

    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('Failed host lookup') ||
        text.contains('ClientException') ||
        text.contains('Connection')) {
      return const KosRepositoryException(
        'Koneksi gagal. Periksa internet Anda lalu coba lagi.',
      );
    }

    return const KosRepositoryException(
      'Terjadi kesalahan saat memuat data kos. Silakan coba lagi.',
    );
  }
}
