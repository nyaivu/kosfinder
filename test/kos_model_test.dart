import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeKosDataSource implements KosRemoteDataSource {
  List<Map<String, dynamic>> listResponse = [];
  Map<String, dynamic>? detailResponse;
  Object? errorToThrow;

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async {
    if (errorToThrow != null) throw errorToThrow!;
    return listResponse;
  }

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async {
    if (errorToThrow != null) throw errorToThrow!;
    return detailResponse;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchOwnerKosList(String ownerId) async =>
      [];

  @override
  Future<Map<String, dynamic>> createKos(Map<String, dynamic> data) async =>
      data;

  @override
  Future<Map<String, dynamic>> updateKos(
          String id, Map<String, dynamic> data) async =>
      data;

  @override
  Future<void> deleteKos(String id) async {}
}

void main() {
  group('Kos model', () {
    test('fromJson dan toJson memetakan seluruh field dengan benar', () {
      final json = <String, dynamic>{
        'id': 'kos-1',
        'owner_id': 'owner-1',
        'name': 'Kos Melati',
        'area': 'Jimbaran',
        'monthly_price': 1200000,
        'facilities': ['AC', 'Wi-Fi'],
        'is_available': true,
        'description': 'Dekat kampus',
        'created_at': '2026-11-28T10:00:00.000Z',
        'updated_at': '2026-11-28T11:00:00.000Z',
      };

      final kos = Kos.fromJson(json);

      expect(kos.id, 'kos-1');
      expect(kos.ownerId, 'owner-1');
      expect(kos.name, 'Kos Melati');
      expect(kos.area, 'Jimbaran');
      expect(kos.monthlyPrice, 1200000);
      expect(kos.facilities, ['AC', 'Wi-Fi']);
      expect(kos.isAvailable, isTrue);
      expect(kos.description, 'Dekat kampus');
      expect(kos.createdAt, DateTime.utc(2026, 11, 28, 10));
      expect(kos.updatedAt, DateTime.utc(2026, 11, 28, 11));
      expect(kos.toJson(), json);
    });

    test('fromJson memakai nilai default aman jika field opsional kosong', () {
      final kos = Kos.fromJson({
        'id': 'kos-2',
        'owner_id': 'owner-2',
        'name': 'Kos Mawar',
        'area': 'Denpasar',
        'monthly_price': 850000.0,
      });

      expect(kos.monthlyPrice, 850000);
      expect(kos.facilities, isEmpty);
      expect(kos.isAvailable, isTrue);
      expect(kos.description, '');
      expect(kos.createdAt, isNull);
    });
  });

  group('KosRepository', () {
    late _FakeKosDataSource fakeDataSource;
    late KosRepository repository;

    setUp(() {
      fakeDataSource = _FakeKosDataSource();
      repository = KosRepository(dataSource: fakeDataSource);
    });

    test('fetchKosList mengembalikan daftar Kos saat data tersedia', () async {
      fakeDataSource.listResponse = [
        {
          'id': 'kos-1',
          'owner_id': 'owner-1',
          'name': 'Kos Melati',
          'area': 'Jimbaran',
          'monthly_price': 1200000,
          'facilities': ['AC', 'Wi-Fi'],
          'is_available': true,
          'description': '',
        },
      ];

      final result = await repository.fetchKosList();

      expect(result, hasLength(1));
      expect(result.first.name, 'Kos Melati');
      expect(result.first.monthlyPrice, 1200000);
    });

    test('fetchKosList mengembalikan list kosong jika data server kosong',
        () async {
      fakeDataSource.listResponse = [];

      final result = await repository.fetchKosList();

      expect(result, isEmpty);
    });

    test('fetchKosList memetakan SocketException ke pesan koneksi gagal',
        () async {
      fakeDataSource.errorToThrow = const SocketException('No internet');

      await expectLater(
        repository.fetchKosList(),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('Koneksi gagal'),
          ),
        ),
      );
    });

    test('fetchKosList memetakan TimeoutException ke pesan koneksi gagal',
        () async {
      fakeDataSource.errorToThrow = TimeoutException('Timed out');

      await expectLater(
        repository.fetchKosList(),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('Koneksi gagal'),
          ),
        ),
      );
    });

    test('fetchKosList memetakan PostgrestException ke pesan gagal server',
        () async {
      fakeDataSource.errorToThrow = const PostgrestException(message: 'error');

      await expectLater(
        repository.fetchKosList(),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('Gagal memuat data kos'),
          ),
        ),
      );
    });

    test('fetchKosDetail mengembalikan Kos saat ditemukan', () async {
      fakeDataSource.detailResponse = {
        'id': 'kos-1',
        'owner_id': 'owner-1',
        'name': 'Kos Melati',
        'area': 'Jimbaran',
        'monthly_price': 1200000,
        'facilities': ['Wi-Fi'],
        'is_available': false,
        'description': 'Kamar mandi dalam',
      };

      final kos = await repository.fetchKosDetail('kos-1');

      expect(kos.id, 'kos-1');
      expect(kos.isAvailable, isFalse);
      expect(kos.description, 'Kamar mandi dalam');
    });

    test('fetchKosDetail melempar KosRepositoryException jika tidak ditemukan',
        () async {
      fakeDataSource.detailResponse = null;

      await expectLater(
        repository.fetchKosDetail('kos-tidak-ada'),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('tidak ditemukan'),
          ),
        ),
      );
    });

    test('fetchKosDetail memetakan SocketException ke pesan koneksi gagal',
        () async {
      fakeDataSource.errorToThrow = const SocketException('Offline');

      await expectLater(
        repository.fetchKosDetail('kos-1'),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('Koneksi gagal'),
          ),
        ),
      );
    });
  });
}
