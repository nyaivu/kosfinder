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

/// Implementasi sumber data `kos` menggunakan Supabase client.
class SupabaseKosDataSource implements KosRemoteDataSource {
  final SupabaseClient _client;

  const SupabaseKosDataSource(this._client);

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async {
    final rows = await _client
        .from('kos')
        .select()
        .order('created_at', ascending: false);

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

  /// Mengambil daftar semua kos yang tersedia di server.
  Future<List<Kos>> fetchKosList() async {
    try {
      final rows = await _dataSource.fetchKosList();
      return rows.map(Kos.fromJson).toList();
    } catch (error) {
      throw _mapError(error);
    }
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
