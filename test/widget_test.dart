import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:sibekas_mobile/app.dart';
import 'package:sibekas_mobile/core/api_client.dart';
import 'fixtures.dart';

/// Tombol di navbar bawah. Footer punya tulisan yang sama (misalnya
/// "Keranjang"), jadi pencariannya dibatasi ke navbar saja.
Finder navItem(String label) {
  return find.descendant(
    of: find.byType(BottomNavigationBar),
    matching: find.text(label),
  );
}

void main() {
  testWidgets('Onboarding opens login before showing app navigation', (
    tester,
  ) async {
    final api = ApiClient(
      client: MockClient((request) async => fixtureResponse(request)),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(SiBekasApp(api: api));
    await tester.pumpAndSettle();
    expect(find.text('Mulai'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang kembali!'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Login opens profile, cart and orders with server data then logout clears access',
    (tester) async {
      final requests = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          requests.add(request.url.path);
          return fixtureResponse(request);
        }),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(SiBekasApp(api: api));
      await tester.pumpAndSettle();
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
      final submit = find.widgetWithText(FilledButton, 'Masuk');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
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
      await tester.tap(navItem('Ulasan'));
      await tester.pumpAndSettle();
      expect(find.text('Ulasan & rating'), findsOneWidget);
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(api.isLoggedIn, isFalse);
      expect(find.text('Mulai'), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsNothing);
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
    var failing = true;
    final queries = <String?>[];
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/products/')) {
          queries.add(request.url.queryParameters['q']);
          if (failing) {
            return jsonResponse({'detail': 'Server sedang sibuk.'}, 503);
          }
        }
        return fixtureResponse(request);
      }),
    );
    addTearDown(api.dispose);
    await api.login('mahasiswa_ui', 'test-password');
    await tester.pumpWidget(SiBekasApp(api: api));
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
