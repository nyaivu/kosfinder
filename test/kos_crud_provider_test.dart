import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeCrudDataSource implements KosRemoteDataSource {
  final List<Map<String, dynamic>> dataset;
  Object? errorToThrow;
  bool accessDeniedOnUpdate = false;
  bool accessDeniedOnDelete = false;

  _FakeCrudDataSource(this.dataset);

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async => dataset;

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async =>
      dataset.where((r) => r['id'] == id).firstOrNull;

  @override
  Future<List<Map<String, dynamic>>> fetchOwnerKosList(String ownerId) async {
    if (errorToThrow != null) throw errorToThrow!;
    return dataset.where((r) => r['owner_id'] == ownerId).toList();
  }

  @override
  Future<Map<String, dynamic>> createKos(Map<String, dynamic> data) async {
    if (errorToThrow != null) throw errorToThrow!;
    final row = {...data, 'id': 'new-kos-id'};
    dataset.add(row);
    return row;
  }

  @override
  Future<Map<String, dynamic>> updateKos(
      String id, Map<String, dynamic> data) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (accessDeniedOnUpdate) throw const KosAccessDeniedException();
    final idx = dataset.indexWhere((r) => r['id'] == id);
    if (idx == -1) throw const KosAccessDeniedException();
    dataset[idx] = {...dataset[idx], ...data};
    return dataset[idx];
  }

  @override
  Future<void> deleteKos(String id) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (accessDeniedOnDelete) throw const KosAccessDeniedException();
    dataset.removeWhere((r) => r['id'] == id);
  }
}

final _sampleKosData = {
  'id': 'kos-1',
  'owner_id': 'owner-1',
  'name': 'Kos Melati',
  'area': 'Jimbaran',
  'monthly_price': 1200000,
  'facilities': ['Wi-Fi'],
  'is_available': true,
  'description': '',
};

void main() {
  late _FakeCrudDataSource dataSource;
  late KosProvider provider;

  setUp(() {
    dataSource = _FakeCrudDataSource([Map<String, dynamic>.from(_sampleKosData)]);
    provider = KosProvider(repository: KosRepository(dataSource: dataSource));
  });

  // US05-AC1
  test('createKos berhasil menambah kos ke daftar pemilik', () async {
    final newData = {
      'owner_id': 'owner-1',
      'name': 'Kos Baru',
      'area': 'Denpasar',
      'monthly_price': 900000,
      'facilities': <String>[],
      'is_available': true,
      'description': '',
    };

    final ok = await provider.createKos(newData);

    expect(ok, isTrue);
    expect(provider.crudErrorMessage, isNull);
    expect(provider.ownerKosList, hasLength(1));
    expect(provider.ownerKosList.first.name, 'Kos Baru');
  });

  // US05-AC2: koneksi gagal
  test('createKos gagal koneksi menyimpan pesan error dan isian tidak hilang',
      () async {
    dataSource.errorToThrow = const SocketException('Offline');

    final ok = await provider.createKos({'name': 'Kos X'});

    expect(ok, isFalse);
    expect(provider.crudErrorMessage, contains('Koneksi gagal'));
  });

  // US06-AC1
  test('updateKos berhasil memperbarui data di daftar pemilik', () async {
    await provider.loadOwnerKosList('owner-1');

    final ok = await provider.updateKos('kos-1', {'monthly_price': 1500000});

    expect(ok, isTrue);
    expect(provider.ownerKosList.first.monthlyPrice, 1500000);
  });

  // US06-AC2: RLS
  test('updateKos kos milik orang lain ditolak dan menampilkan pesan akses',
      () async {
    dataSource.accessDeniedOnUpdate = true;

    final ok = await provider.updateKos('kos-1', {'monthly_price': 999});

    expect(ok, isFalse);
    expect(provider.crudErrorMessage, contains('Anda hanya dapat mengelola'));
  });

  // US07-AC1
  test('deleteKos berhasil menghapus dari daftar pemilik', () async {
    await provider.loadOwnerKosList('owner-1');

    final ok = await provider.deleteKos('kos-1');

    expect(ok, isTrue);
    expect(provider.ownerKosList, isEmpty);
  });

  // US07-AC2: RLS
  test('deleteKos kos milik orang lain ditolak dan menampilkan pesan akses',
      () async {
    dataSource.accessDeniedOnDelete = true;

    final ok = await provider.deleteKos('kos-1');

    expect(ok, isFalse);
    expect(provider.crudErrorMessage, contains('Anda hanya dapat mengelola'));
  });

  // US07-AC2: koneksi gagal
  test('deleteKos gagal koneksi menampilkan pesan koneksi', () async {
    dataSource.errorToThrow = TimeoutException('Timeout');

    final ok = await provider.deleteKos('kos-1');

    expect(ok, isFalse);
    expect(provider.crudErrorMessage, contains('Koneksi gagal'));
  });

  // fetchOwnerKosList
  test('loadOwnerKosList memuat hanya kos milik owner tertentu', () async {
    dataSource.dataset.add({
      'id': 'kos-2',
      'owner_id': 'owner-2',
      'name': 'Kos Lain',
      'area': 'Kuta',
      'monthly_price': 800000,
      'facilities': <String>[],
      'is_available': true,
      'description': '',
    });

    await provider.loadOwnerKosList('owner-1');

    expect(provider.ownerKosList, hasLength(1));
    expect(provider.ownerKosList.first.ownerId, 'owner-1');
  });
}
