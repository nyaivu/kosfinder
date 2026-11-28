import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

class _FakeKosDataSource implements KosRemoteDataSource {
  List<Map<String, dynamic>> listResponse = [];
  Map<String, dynamic>? detailResponse;
  Object? listError;
  Object? detailError;

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async {
    if (listError != null) throw listError!;
    return listResponse;
  }

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async {
    if (detailError != null) throw detailError!;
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
  late _FakeKosDataSource dataSource;
  late KosProvider provider;

  setUp(() {
    dataSource = _FakeKosDataSource();
    provider = KosProvider(
      repository: KosRepository(dataSource: dataSource),
    );
  });

  testWidgets('US03-AC1: ketuk kos di daftar membuka detail lengkap',
      (tester) async {
    final kosJson = {
      'id': 'kos-1',
      'owner_id': 'owner-1',
      'name': 'Kos Melati',
      'area': 'Jimbaran',
      'monthly_price': 1250000,
      'facilities': ['AC', 'Wi-Fi', 'Kamar Mandi Dalam'],
      'is_available': true,
      'description': 'Dekat gerbang utama kampus.',
    };
    dataSource.listResponse = [kosJson];
    dataSource.detailResponse = kosJson;

    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>.value(
        value: provider,
        child: const MaterialApp(home: KosListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kos Melati'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Kos'), findsOneWidget);
    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Jimbaran'), findsOneWidget);
    expect(find.text('Rp 1.250.000 / bulan'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);
    expect(find.text('AC'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('Kamar Mandi Dalam'), findsOneWidget);
    expect(find.text('Dekat gerbang utama kampus.'), findsOneWidget);
  });

  testWidgets(
      'US03-AC2: tampil pesan gagal muat dan tombol coba lagi saat luring',
      (tester) async {
    dataSource.detailError = const SocketException('Offline');

    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>.value(
        value: provider,
        child: const MaterialApp(
          home: KosDetailScreen(kosId: 'kos-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Koneksi gagal'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    dataSource.detailError = null;
    dataSource.detailResponse = {
      'id': 'kos-1',
      'owner_id': 'owner-1',
      'name': 'Kos Kenanga',
      'area': 'Ubud',
      'monthly_price': 1500000,
      'facilities': ['Wi-Fi'],
      'is_available': false,
      'description': '',
    };

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Kenanga'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
  });
}
