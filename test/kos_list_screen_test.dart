import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

class _FakeKosDataSource implements KosRemoteDataSource {
  List<Map<String, dynamic>> listResponse = [];
  Object? errorToThrow;

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async {
    if (errorToThrow != null) throw errorToThrow!;
    return listResponse;
  }

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async => null;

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

Widget _buildTestApp(KosProvider provider) {
  return ChangeNotifierProvider<KosProvider>.value(
    value: provider,
    child: const MaterialApp(
      home: KosListScreen(),
    ),
  );
}

void main() {
  late _FakeKosDataSource dataSource;
  late KosProvider provider;

  setUp(() {
    dataSource = _FakeKosDataSource();
    provider = KosProvider(
      repository: KosRepository(dataSource: dataSource),
    );
  });

  testWidgets('US01-AC1: menampilkan daftar kos tanpa login saat data tersedia',
      (tester) async {
    dataSource.listResponse = [
      {
        'id': 'kos-1',
        'owner_id': 'owner-1',
        'name': 'Kos Melati',
        'area': 'Jimbaran',
        'monthly_price': 1200000,
        'facilities': ['AC', 'Wi-Fi'],
        'is_available': true,
        'description': 'Dekat kampus',
      },
    ];

    await tester.pumpWidget(_buildTestApp(provider));
    await tester.pumpAndSettle();

    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Jimbaran'), findsOneWidget);
    expect(find.text('Rp 1.200.000 / bulan'), findsOneWidget);
    expect(find.text('AC, Wi-Fi'), findsOneWidget);
  });

  testWidgets('US01-AC2: menampilkan pesan kosong jika belum ada data kos',
      (tester) async {
    dataSource.listResponse = [];

    await tester.pumpWidget(_buildTestApp(provider));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada kos tersedia'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsOneWidget);
  });

  testWidgets(
      'US01-AC3: menampilkan pesan koneksi gagal dan tombol coba lagi saat luring',
      (tester) async {
    dataSource.errorToThrow = const SocketException('Offline');

    await tester.pumpWidget(_buildTestApp(provider));
    await tester.pumpAndSettle();

    expect(find.textContaining('Koneksi gagal'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    dataSource.errorToThrow = null;
    dataSource.listResponse = [
      const Kos(
        id: 'kos-2',
        ownerId: 'owner-1',
        name: 'Kos Anggrek',
        area: 'Denpasar',
        monthlyPrice: 900000,
        facilities: ['Parkir'],
        isAvailable: true,
      ).toJson(),
    ];

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Anggrek'), findsOneWidget);
  });
}
