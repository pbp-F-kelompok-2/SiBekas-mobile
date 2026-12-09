import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:sibekas_mobile/app.dart';
import 'package:sibekas_mobile/core/api_client.dart';
import 'package:sibekas_mobile/core/theme.dart';
import 'fixtures.dart';
import 'package:sibekas_mobile/core/session_store.dart';

class MemorySessionStore extends SessionStore {
  MemorySessionStore();
  SavedSession? _saved;

  @override
  Future<SavedSession?> read() async => _saved;

  @override
  Future<void> save(String token, String? username, bool isStaff) async {
    _saved = SavedSession(token, username, isStaff);
  }

  @override
  Future<void> clear() async {
    _saved = null;
  }
}

/// Tombol di navbar bawah. Halaman lain bisa punya tulisan yang sama
/// (misalnya "Keranjang"), jadi pencariannya dibatasi ke navbar saja.
Finder navItem(String label) {
  return find.descendant(
    of: find.byType(BottomNavigationBar),
    matching: find.text(label),
  );
}

/// Dari onboarding sampai berhasil masuk lewat layar login.
Future<void> loginThroughOnboarding(WidgetTester tester) async {
  await tester.tap(find.text('Mulai'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Username'),
    'mahasiswa_ui',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Kata sandi'),
    'test-password',
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Belum login menampilkan onboarding, masuk, dan daftar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = ApiClient(
      client: MockClient((request) async => fixtureResponse(request)),
      sessionStore: MemorySessionStore(),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(SiBekasApp(api: api));
    await tester.pumpAndSettle();

    expect(find.text('Barang lama, cerita baru'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);

    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang kembali!'), findsOneWidget);

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Buat akun SiBekas'), findsOneWidget);

    await tester.tap(find.text('Sudah punya akun? Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang kembali!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sesi login dipulihkan saat aplikasi dibuka ulang', (
    tester,
  ) async {
    final store = MemorySessionStore();
    final first = ApiClient(
      client: MockClient((request) async => fixtureResponse(request)),
      sessionStore: store,
    );
    addTearDown(first.dispose);
    await first.login('mahasiswa_ui', 'test-password');
    expect(first.isLoggedIn, isTrue);

    // Simulasi app ditutup lalu dibuka lagi: ApiClient baru, store sama.
    final second = ApiClient(
      client: MockClient((request) async => fixtureResponse(request)),
      sessionStore: store,
    );
    addTearDown(second.dispose);
    expect(second.isLoggedIn, isFalse);
    await second.restoreSession();
    expect(second.isLoggedIn, isTrue);
    expect(second.username, isNotNull);

    // Setelah logout, sesi tersimpan ikut terhapus.
    await second.logout();
    expect(second.isLoggedIn, isFalse);
    expect(await store.read(), isNull);
  });
  
  testWidgets(
    'Login opens profile, cart and orders with server data then logout returns to onboarding',
    (tester) async {
      final requests = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          requests.add(request.url.path);
          return fixtureResponse(request);
        }),
        sessionStore: MemorySessionStore(),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(SiBekasApp(api: api));
      await tester.pumpAndSettle();
      await loginThroughOnboarding(tester);
      expect(api.isLoggedIn, isTrue);
      // Angka keranjang di header dan navbar diambil dari server saat login.
      expect(api.cartCount, 2);
      expect(find.text('2'), findsNWidgets(2));
      await tester.tap(navItem('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Mahasiswa UI'), findsOneWidget);
      await tester.tap(navItem('Keranjang'));
      await tester.pumpAndSettle();
      expect(find.text('Subtotal (2 barang)'), findsOneWidget);
      await tester.tap(navItem('Pesanan'));
      await tester.pumpAndSettle();
      expect(find.text('SB-261116-ABCD1234'), findsOneWidget);
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(api.isLoggedIn, isFalse);
      // Setelah keluar, aplikasi kembali ke onboarding.
      expect(find.text('Mulai'), findsOneWidget);

      expect(
        requests,
        containsAll(['/api/v1/profile/', '/api/v1/cart/', '/api/v1/orders/']),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Network failure offers retry and search is sent to API', (
    tester,
  ) async {
    var failing = false;
    final queries = <String?>[];
    final api = ApiClient(
      client: MockClient((request) async {
        queries.add(request.url.queryParameters['q']);
        if (failing) {
          return jsonResponse({'detail': 'Server sedang sibuk.'}, 503);
        }
        return fixtureResponse(request);
      }),
      sessionStore: MemorySessionStore(),
    );
    addTearDown(api.dispose);
    // Katalog butuh login, jadi masuk dulu lalu pasang AppShell langsung.
    await api.login('mahasiswa_ui', 'test-password');
    failing = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: AppShell(api: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Server sedang sibuk.'), findsOneWidget);
    failing = false;
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Buku Kalkulus UI'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'kalkulus');
    await tester.ensureVisible(find.byTooltip('Cari produk'));
    await tester.tap(find.byTooltip('Cari produk'));
    await tester.pumpAndSettle();
    expect(queries.last, 'kalkulus');
    expect(tester.takeException(), isNull);
  });
}
