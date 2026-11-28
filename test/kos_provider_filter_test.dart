import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _SearchableFakeDataSource implements SearchableKosRemoteDataSource {
  final List<Map<String, dynamic>> dataset;
  String? lastQuery;
  int? lastMaxPrice;
  List<String> lastFacilities = const [];

  _SearchableFakeDataSource(this.dataset);

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() => searchKos();

  @override
  Future<List<Map<String, dynamic>>> searchKos({
    String? query,
    int? maxPrice,
    List<String> facilities = const [],
  }) async {
    lastQuery = query;
    lastMaxPrice = maxPrice;
    lastFacilities = facilities;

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
  late _SearchableFakeDataSource dataSource;
  late KosProvider provider;

  final sampleDataset = [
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
      'monthly_price': 1600000,
      'facilities': ['AC', 'Wi-Fi', 'Kamar Mandi Dalam'],
      'is_available': true,
      'description': '',
    },
    {
      'id': '3',
      'owner_id': 'owner-2',
      'name': 'Kos Kenanga',
      'area': 'Denpasar',
      'monthly_price': 1300000,
      'facilities': ['AC', 'Wi-Fi'],
      'is_available': true,
      'description': '',
    },
  ];

  setUp(() {
    dataSource = _SearchableFakeDataSource(sampleDataset);
    provider = KosProvider(
      repository: KosRepository(dataSource: dataSource),
    );
  });

  test('US02-AC1: mencari berdasarkan nama atau area', () async {
    await provider.applyFilters(query: 'Denpasar');

    expect(dataSource.lastQuery, 'Denpasar');
    expect(provider.hasActiveFilters, isTrue);
    expect(provider.kosList.map((e) => e.id), ['3']);
  });

  test('US02-AC1: kombinasi kata kunci, harga maksimal, dan fasilitas utama',
      () async {
    await provider.applyFilters(
      query: 'Jimbaran',
      maxPrice: 1500000,
      facilities: {'Wi-Fi'},
    );

    expect(dataSource.lastQuery, 'Jimbaran');
    expect(dataSource.lastMaxPrice, 1500000);
    expect(dataSource.lastFacilities, ['Wi-Fi']);
    expect(provider.kosList.map((e) => e.id), ['1']);
  });

  test('US02-AC2: mengembalikan daftar kosong jika tidak ada yang cocok',
      () async {
    await provider.applyFilters(
      query: 'Singaraja',
      maxPrice: 500000,
      facilities: {'AC'},
    );

    expect(provider.kosList, isEmpty);
    expect(provider.hasActiveFilters, isTrue);

    await provider.resetFilters();

    expect(provider.hasActiveFilters, isFalse);
    expect(provider.kosList, hasLength(3));
  });
}
