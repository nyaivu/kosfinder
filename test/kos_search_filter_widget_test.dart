import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

class _SearchableFakeDataSource implements SearchableKosRemoteDataSource {
  final List<Map<String, dynamic>> dataset;

  _SearchableFakeDataSource(this.dataset);

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() => searchKos();

  @override
  Future<List<Map<String, dynamic>>> searchKos({
    String? query,
    int? maxPrice,
    List<String> facilities = const [],
  }) async {
    return dataset.where((row) {
      final name = (row['name'] as String).toLowerCase();
      final area = (row['area'] as String).toLowerCase();
      final price = row['monthly_price'] as int;
      final rowFacilities = List<String>.from(row['facilities'] as List);

      if (query != null && query.isNotEmpty) {
        final q = query.toLowerCase();
        if (!name.contains(q) && !area.contains(q)) return false;
      }
      if (maxPrice != null && price > maxPrice) return false;
      if (facilities.isNotEmpty &&
          !facilities.every((item) => rowFacilities.contains(item))) {
        return false;
      }
      return true;
    }).toList();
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

void main() {
  late KosProvider provider;

  setUp(() {
    final dataSource = _SearchableFakeDataSource([
      {
        'id': '1',
        'owner_id': 'owner-1',
        'name': 'Kos Melati',
        'area': 'Jimbaran',
        'monthly_price': 1000000,
        'facilities': ['Wi-Fi', 'Parkir'],
        'is_available': true,
        'description': '',
      },
      {
        'id': '2',
        'owner_id': 'owner-1',
        'name': 'Kos Mawar',
        'area': 'Jimbaran',
        'monthly_price': 1800000,
        'facilities': ['AC', 'Wi-Fi'],
        'is_available': true,
        'description': '',
      },
      {
        'id': '3',
        'owner_id': 'owner-2',
        'name': 'Kos Kenanga',
        'area': 'Denpasar',
        'monthly_price': 1200000,
        'facilities': ['AC', 'Wi-Fi'],
        'is_available': true,
        'description': '',
      },
    ]);
    provider = KosProvider(
      repository: KosRepository(dataSource: dataSource),
    );
  });

  testWidgets('US02-AC1: cari area dan filter harga maksimal + fasilitas',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>.value(
        value: provider,
        child: const MaterialApp(home: KosListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Kos Mawar'), findsOneWidget);
    expect(find.text('Kos Kenanga'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).first,
      'Jimbaran',
    );
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Harga maksimal per bulan (Rp)'),
      '1500000',
    );
    await tester.tap(find.widgetWithText(FilterChip, 'Wi-Fi'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Kos Mawar'), findsNothing);
    expect(find.text('Kos Kenanga'), findsNothing);
  });

  testWidgets('US02-AC2: hasil kosong tampil pesan dan tombol Reset Filter',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>.value(
        value: provider,
        child: const MaterialApp(home: KosListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'TidakAda');
    await tester.tap(find.byTooltip('Cari'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kos yang sesuai kriteria'), findsOneWidget);
    expect(find.text('Reset Filter'), findsOneWidget);

    await tester.tap(find.text('Reset Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Kos Mawar'), findsOneWidget);
    expect(find.text('Kos Kenanga'), findsOneWidget);
  });
}
