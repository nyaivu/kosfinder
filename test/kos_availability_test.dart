import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:kosfinder/screens/owner_kos_list_screen.dart';
import 'package:provider/provider.dart';

class _FakeAvailabilityDataSource implements KosRemoteDataSource {
  final List<Map<String, dynamic>> dataset;
  bool shouldFailUpdate = false;

  _FakeAvailabilityDataSource(this.dataset);

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async => dataset;

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async {
    final idx = dataset.indexWhere((r) => r['id'] == id);
    return idx == -1 ? null : dataset[idx];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchOwnerKosList(String ownerId) async =>
      dataset.where((r) => r['owner_id'] == ownerId).toList();

  @override
  Future<Map<String, dynamic>> createKos(Map<String, dynamic> data) async =>
      data;

  @override
  Future<Map<String, dynamic>> updateKos(
      String id, Map<String, dynamic> data) async {
    if (shouldFailUpdate) {
      throw const KosAccessDeniedException();
    }
    final idx = dataset.indexWhere((r) => r['id'] == id);
    if (idx == -1) throw const KosAccessDeniedException();
    dataset[idx] = {...dataset[idx], ...data};
    return dataset[idx];
  }

  @override
  Future<void> deleteKos(String id) async {}
}

class _FakeAuthDataSource implements AuthRemoteDataSource {
  final AuthUserInfo _user;

  _FakeAuthDataSource(this._user);

  @override
  AuthUserInfo? get currentUser => _user;

  @override
  Future<AuthResult> signIn(
          {required String email, required String password}) async =>
      AuthResult(user: _user, hasSession: true);

  @override
  Future<AuthResult> signUp(
          {required String email, required String password}) async =>
      AuthResult(user: _user, hasSession: true);

  @override
  Future<void> signOut() async {}
}

void main() {
  const ownerId = 'owner-1';

  Map<String, dynamic> kosRow({bool isAvailable = true}) => {
        'id': 'kos-1',
        'owner_id': ownerId,
        'name': 'Kos Kenanga',
        'area': 'Jimbaran',
        'monthly_price': 1100000,
        'facilities': ['AC', 'Wi-Fi'],
        'is_available': isAvailable,
        'description': 'Nyaman dan tenang',
      };

  testWidgets(
      'US06-AC1: toggle ketersediaan di OwnerKosListScreen mengubah Tersedia ke Penuh',
      (tester) async {
    final ds = _FakeAvailabilityDataSource([kosRow(isAvailable: true)]);
    final kosProvider = KosProvider(repository: KosRepository(dataSource: ds));
    final authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerId, email: 'pemilik@kos.id'),
        ),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: const MaterialApp(home: OwnerKosListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Status: Tersedia'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.text('Status: Penuh'), findsOneWidget);
    expect(ds.dataset.first['is_available'], isFalse);
  });

  testWidgets(
      'US06-AC2: gagal toggle ketersediaan menampilkan SnackBar dan menjaga status lama',
      (tester) async {
    final ds = _FakeAvailabilityDataSource([kosRow(isAvailable: true)]);
    final kosProvider = KosProvider(repository: KosRepository(dataSource: ds));
    final authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerId, email: 'pemilik@kos.id'),
        ),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: const MaterialApp(home: OwnerKosListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    ds.shouldFailUpdate = true;

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.text('Status: Tersedia'), findsOneWidget);
    expect(
      find.text('Akses ditolak. Anda hanya dapat mengelola kos milik Anda.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'US03-AC1: KosListScreen dan KosDetailScreen menampilkan badge Tersedia dan Penuh',
      (tester) async {
    final ds = _FakeAvailabilityDataSource([
      kosRow(isAvailable: true),
      {
        'id': 'kos-2',
        'owner_id': ownerId,
        'name': 'Kos Dahlia',
        'area': 'Denpasar',
        'monthly_price': 1300000,
        'facilities': ['Wi-Fi'],
        'is_available': false,
        'description': '',
      },
    ]);
    final kosProvider = KosProvider(repository: KosRepository(dataSource: ds));
    final authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerId, email: 'pemilik@kos.id'),
        ),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: const MaterialApp(home: KosListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tersedia'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);

    await tester.tap(find.text('Kos Dahlia'));
    await tester.pumpAndSettle();

    expect(find.byType(KosDetailScreen), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
  });
}
