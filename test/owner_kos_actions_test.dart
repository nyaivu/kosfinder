import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/owner_kos_list_screen.dart';
import 'package:provider/provider.dart';

class _FakeRlsCrudDataSource implements KosRemoteDataSource {
  final List<Map<String, dynamic>> dataset;
  String activeUserId;

  _FakeRlsCrudDataSource({
    required this.dataset,
    required this.activeUserId,
  });

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async => dataset;

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async => null;

  @override
  Future<List<Map<String, dynamic>>> fetchOwnerKosList(String ownerId) async =>
      dataset.where((r) => r['owner_id'] == ownerId).toList();

  @override
  Future<Map<String, dynamic>> createKos(Map<String, dynamic> data) async {
    final row = {...data, 'id': 'new-id'};
    dataset.add(row);
    return row;
  }

  @override
  Future<Map<String, dynamic>> updateKos(
      String id, Map<String, dynamic> data) async {
    final idx = dataset.indexWhere((r) => r['id'] == id);
    if (idx == -1 || dataset[idx]['owner_id'] != activeUserId) {
      throw const KosAccessDeniedException();
    }
    dataset[idx] = {...dataset[idx], ...data};
    return dataset[idx];
  }

  @override
  Future<void> deleteKos(String id) async {
    final idx = dataset.indexWhere((r) => r['id'] == id);
    if (idx == -1 || dataset[idx]['owner_id'] != activeUserId) {
      throw const KosAccessDeniedException();
    }
    dataset.removeAt(idx);
  }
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

Widget _buildOwnerApp({
  required KosProvider kosProvider,
  required AuthProvider authProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
    ],
    child: const MaterialApp(home: OwnerKosListScreen()),
  );
}

void main() {
  const ownerA = 'owner-a';
  const ownerB = 'owner-b';

  Map<String, dynamic> sampleKosA() => {
        'id': 'kos-a1',
        'owner_id': ownerA,
        'name': 'Kos Anggrek',
        'area': 'Jimbaran',
        'monthly_price': 1200000,
        'facilities': ['AC', 'Wi-Fi'],
        'is_available': true,
        'description': 'Dekat kampus',
      };

  testWidgets('US06-AC1: pemilik dapat mengubah data kos miliknya',
      (tester) async {
    final ds = _FakeRlsCrudDataSource(
      dataset: [sampleKosA()],
      activeUserId: ownerA,
    );
    final kosProvider = KosProvider(repository: KosRepository(dataSource: ds));
    final authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerA, email: 'a@kos.id'),
        ),
      ),
    );

    await tester.pumpWidget(
      _buildOwnerApp(kosProvider: kosProvider, authProvider: authProvider),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kos Anggrek'), findsOneWidget);

    await tester.tap(find.byTooltip('Ubah'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah Data Kos'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Kos *'),
      'Kos Anggrek Baru',
    );

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Anggrek Baru'), findsOneWidget);
    expect(ds.dataset.first['name'], 'Kos Anggrek Baru');
  });

  testWidgets('US06-AC2: penolakan RLS saat akun B mencoba mengubah kos akun A',
      (tester) async {
    final ds = _FakeRlsCrudDataSource(
      dataset: [sampleKosA()],
      activeUserId: ownerA,
    );
    final kosProvider = KosProvider(repository: KosRepository(dataSource: ds));
    final authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerA, email: 'a@kos.id'),
        ),
      ),
    );

    await tester.pumpWidget(
      _buildOwnerApp(kosProvider: kosProvider, authProvider: authProvider),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ubah'));
    await tester.pumpAndSettle();

    // Simulasikan sesi/RLS di server menolak karena pemilik aktif adalah ownerB
    ds.activeUserId = ownerB;

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Kos *'),
      'Kos Bajakan',
    );
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah Data Kos'), findsOneWidget);
    expect(
      find.text('Akses ditolak. Anda hanya dapat mengelola kos milik Anda.'),
      findsOneWidget,
    );
    expect(ds.dataset.first['name'], 'Kos Anggrek');
  });

  testWidgets('US07-AC1: pemilik dapat menghapus kos setelah konfirmasi',
      (tester) async {
    final ds = _FakeRlsCrudDataSource(
      dataset: [sampleKosA()],
      activeUserId: ownerA,
    );
    final kosProvider = KosProvider(repository: KosRepository(dataSource: ds));
    final authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerA, email: 'a@kos.id'),
        ),
      ),
    );

    await tester.pumpWidget(
      _buildOwnerApp(kosProvider: kosProvider, authProvider: authProvider),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus Kos'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(ds.dataset, isEmpty);
    expect(find.text('Belum ada kos yang ditambahkan.'), findsOneWidget);
  });

  testWidgets('US07-AC1: batal pada dialog konfirmasi tidak menghapus kos',
      (tester) async {
    final ds = _FakeRlsCrudDataSource(
      dataset: [sampleKosA()],
      activeUserId: ownerA,
    );
    final kosProvider = KosProvider(repository: KosRepository(dataSource: ds));
    final authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerA, email: 'a@kos.id'),
        ),
      ),
    );

    await tester.pumpWidget(
      _buildOwnerApp(kosProvider: kosProvider, authProvider: authProvider),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(ds.dataset, hasLength(1));
    expect(find.text('Kos Anggrek'), findsOneWidget);
  });

  testWidgets('US07-AC2: penolakan RLS saat akun B mencoba menghapus kos akun A',
      (tester) async {
    final ds = _FakeRlsCrudDataSource(
      dataset: [sampleKosA()],
      activeUserId: ownerA,
    );
    final kosProvider = KosProvider(repository: KosRepository(dataSource: ds));
    final authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerA, email: 'a@kos.id'),
        ),
      ),
    );

    await tester.pumpWidget(
      _buildOwnerApp(kosProvider: kosProvider, authProvider: authProvider),
    );
    await tester.pumpAndSettle();

    ds.activeUserId = ownerB;

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(ds.dataset, hasLength(1));
    expect(
      find.text('Akses ditolak. Anda hanya dapat mengelola kos milik Anda.'),
      findsOneWidget,
    );
  });
}
