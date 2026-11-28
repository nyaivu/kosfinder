import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:provider/provider.dart';

class _FakeCrudDataSource implements KosRemoteDataSource {
  final List<Map<String, dynamic>> dataset;
  bool shouldFailCreate = false;

  _FakeCrudDataSource(this.dataset);

  @override
  Future<List<Map<String, dynamic>>> fetchKosList() async => dataset;

  @override
  Future<Map<String, dynamic>?> fetchKosDetail(String id) async => null;

  @override
  Future<List<Map<String, dynamic>>> fetchOwnerKosList(String ownerId) async =>
      dataset.where((r) => r['owner_id'] == ownerId).toList();

  @override
  Future<Map<String, dynamic>> createKos(Map<String, dynamic> data) async {
    if (shouldFailCreate) {
      throw const KosRepositoryException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    }
    final row = {...data, 'id': 'new-id'};
    dataset.add(row);
    return row;
  }

  @override
  Future<Map<String, dynamic>> updateKos(
      String id, Map<String, dynamic> data) async {
    final idx = dataset.indexWhere((r) => r['id'] == id);
    if (idx == -1) throw const KosAccessDeniedException();
    dataset[idx] = {...dataset[idx], ...data};
    return dataset[idx];
  }

  @override
  Future<void> deleteKos(String id) async {
    dataset.removeWhere((r) => r['id'] == id);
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

Widget _buildTestApp({
  required KosProvider kosProvider,
  required AuthProvider authProvider,
  required Widget home,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
    ],
    child: MaterialApp(home: home),
  );
}

void main() {
  late _FakeCrudDataSource crudDataSource;
  late KosProvider kosProvider;
  late AuthProvider authProvider;
  const ownerId = 'owner-1';

  setUp(() {
    crudDataSource = _FakeCrudDataSource([]);
    kosProvider = KosProvider(
      repository: KosRepository(dataSource: crudDataSource),
    );
    authProvider = AuthProvider(
      repository: AuthRepository(
        dataSource: _FakeAuthDataSource(
          const AuthUserInfo(id: ownerId, email: 'pemilik@kos.id'),
        ),
      ),
    );
  });

  testWidgets('US05-AC1: submit form tambah kos valid menyimpan dan menutup halaman',
      (tester) async {
    bool? poppedResult;

    await tester.pumpWidget(
      _buildTestApp(
        kosProvider: kosProvider,
        authProvider: authProvider,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                poppedResult = await Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const KosFormScreen(),
                  ),
                );
              },
              child: const Text('Buka Form'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Form'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Kos Baru'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Kos *'),
      'Kos Melati',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Area / Wilayah *'),
      'Kampus Jimbaran',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga per Bulan (Rp) *'),
      '1500000',
    );

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(poppedResult, isTrue);
    expect(crudDataSource.dataset, hasLength(1));
    expect(crudDataSource.dataset.first['name'], 'Kos Melati');
    expect(crudDataSource.dataset.first['owner_id'], ownerId);
  });

  testWidgets('US05-AC2: validasi form menolak kolom kosong', (tester) async {
    await tester.pumpWidget(
      _buildTestApp(
        kosProvider: kosProvider,
        authProvider: authProvider,
        home: const KosFormScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Nama kos tidak boleh kosong.'), findsOneWidget);
    expect(find.text('Area/wilayah tidak boleh kosong.'), findsOneWidget);
    expect(find.text('Harga harus berupa angka lebih dari 0.'), findsOneWidget);
  });

  testWidgets('US05-AC2: gagal simpan menjaga isian dan menampilkan pesan error',
      (tester) async {
    crudDataSource.shouldFailCreate = true;

    await tester.pumpWidget(
      _buildTestApp(
        kosProvider: kosProvider,
        authProvider: authProvider,
        home: const KosFormScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Kos *'),
      'Kos Mawar',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Area / Wilayah *'),
      'Denpasar',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga per Bulan (Rp) *'),
      '900000',
    );

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Kos Baru'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Kos Mawar'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Denpasar'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '900000'), findsOneWidget);
    expect(
      find.text(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('KosFormScreen mode ubah mengisi field dari existingKos',
      (tester) async {
    const existingKos = Kos(
      id: 'kos-1',
      ownerId: ownerId,
      name: 'Kos Lama',
      area: 'Jimbaran',
      monthlyPrice: 1200000,
      facilities: ['AC', 'Wi-Fi'],
      isAvailable: true,
      description: 'Dekat kampus',
    );

    await tester.pumpWidget(
      _buildTestApp(
        kosProvider: kosProvider,
        authProvider: authProvider,
        home: const KosFormScreen(existingKos: existingKos),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ubah Data Kos'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Kos Lama'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Jimbaran'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '1200000'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Dekat kampus'), findsOneWidget);
  });
}
