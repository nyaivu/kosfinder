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

/// Kontrak sumber data jarak jauh untuk tabel `kos` agar mudah diuji.
abstract interface class KosRemoteDataSource {
  Future<List<Map<String, dynamic>>> fetchKosList();
  Future<Map<String, dynamic>?> fetchKosDetail(String id);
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
        return const KosRepositoryException(
          'Akses ditolak oleh kebijakan server.',
        );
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
