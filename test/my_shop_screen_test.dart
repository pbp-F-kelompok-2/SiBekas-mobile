import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sibekas_mobile/app.dart';
import 'package:sibekas_mobile/core/api_client.dart';
import 'package:sibekas_mobile/features/profile/profile_screen.dart';

import 'fixtures.dart';

Finder _nav(String label) => find.descendant(
  of: find.byType(BottomNavigationBar),
  matching: find.text(label),
);

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  // ListView memperkirakan panjang konten; ulangi sampai posisinya stabil.
  for (var i = 0; i < 3; i++) {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('Toko menampilkan listing milik akun dan mengelola produk', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const category = {
      'id': 4,
      'name': 'Perlengkapan kuliah dan kebutuhan sehari-hari',
      'slug': 'perlengkapan',
    };
    final owned = {
      ...productJson,
      'seller_name': 'mahasiswa_ui',
      'seller_id': 42,
      'category': category,
    };
    final listings = <int, Map<String, dynamic>>{
      2: {...owned, 'id': 2, 'name': 'Tas kuliah', 'stock': 0},
    };
    final mutations = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/v1/categories/') {
          return jsonResponse(paginated([category]));
        }
        if (path == '/api/v1/products/' && request.method == 'GET') {
          if (request.url.queryParameters['page'] == '2') {
            return jsonResponse(paginated(listings.values.toList()));
          }
          return jsonResponse(
            paginated([
              {...productJson, 'seller_id': 17},
              {
                ...owned,
                'id': 9,
                'name': 'Produk tanpa penjual',
                'seller_id': null,
              },
            ], next: listings.isEmpty ? null : '?page=2'),
          );
        }
        if (path == '/api/v1/products/' && request.method == 'POST') {
          mutations.add('POST');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          listings[3] = {...owned, ...body, 'id': 3, 'category': category};
          return jsonResponse(listings[3]!, 201);
        }
        if (path == '/api/v1/products/3/' && request.method == 'PATCH') {
          mutations.add('PATCH');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          listings[3] = {...listings[3]!, ...body, 'category': category};
          return jsonResponse(listings[3]!);
        }
        if (path == '/api/v1/products/3/' && request.method == 'DELETE') {
          mutations.add('DELETE');
          listings.remove(3);
          return http.Response('', 204);
        }
        return fixtureResponse(request);
      }),
    );
    addTearDown(api.dispose);
    await api.login('mahasiswa_ui', 'test-password');
    await tester.pumpWidget(SiBekasApp(api: api));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buka Toko Saya'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      2,
    );
    expect(find.text('Tas kuliah'), findsOneWidget);
    expect(find.text('Stok habis'), findsOneWidget);
    expect(find.text('Buku Kalkulus UI'), findsNothing);
    expect(find.text('Produk tanpa penjual'), findsNothing);

    await tester.tap(find.text('Tambah produk'));
    await tester.pumpAndSettle();
    final name = find.byKey(const ValueKey('field-name'));
    final create = find.text('Tambahkan produk');
    final save = find.text('Simpan perubahan');
    await tester.enterText(name, 'Kipas');
    await tester.enterText(
      find.byKey(const ValueKey('field-description')),
      'Dingin',
    );
    await tester.enterText(
      find.byKey(const ValueKey('field-price')),
      '75000',
    );
    await _reveal(tester, create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(mutations, ['POST']);
    expect(find.text('Kipas'), findsOneWidget);

    Finder action(String name, String tooltip) => find.descendant(
      of: find.ancestor(of: find.text(name), matching: find.byType(Card)),
      matching: find.byTooltip(tooltip),
    );
    final edit = action('Kipas', 'Ubah produk');
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await tester.enterText(name, 'Kipas meja');
    final stock = find.byKey(const ValueKey('field-stock'));
    await _reveal(tester, stock);
    await tester.enterText(stock, '0');
    await _reveal(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(mutations, ['POST', 'PATCH']);
    expect(find.text('Kipas meja'), findsOneWidget);
    expect(find.text('Stok habis'), findsNWidgets(2));

    final delete = action('Kipas meja', 'Hapus produk');
    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(mutations, ['POST', 'PATCH']);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(mutations, ['POST', 'PATCH', 'DELETE']);
    expect(find.text('Kipas meja'), findsNothing);
    expect(find.text('Tas kuliah'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Toko tersedia setelah login dan pintasan profil membuka tabnya',
    (tester) async {
      final api = ApiClient(
        client: MockClient((request) async => fixtureResponse(request)),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(SiBekasApp(api: api));
      await tester.pumpAndSettle();
      expect(_nav('Toko'), findsNothing);
      await api.login('mahasiswa_ui', 'test-password');
      await tester.pumpAndSettle();
      await tester.tap(_nav('Toko'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada produk di toko kamu.'), findsOneWidget);
      expect(find.text('Tambah produk'), findsOneWidget);

      await tester.tap(_nav('Profil'));
      await tester.pumpAndSettle();
      final shortcut = find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.text('Toko Saya'),
      );
      await tester.ensureVisible(shortcut);
      await tester.tap(shortcut);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
            .currentIndex,
        2,
      );
      expect(find.text('Tambah produk'), findsOneWidget);
    },
  );

  testWidgets('Toko bisa muat ulang setelah permintaan gagal', (tester) async {
    var unavailable = true;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/v1/products/' && unavailable) {
          return jsonResponse({'detail': 'Katalog sedang sibuk.'}, 503);
        }
        return fixtureResponse(request);
      }),
    );
    addTearDown(api.dispose);
    await api.login('mahasiswa_ui', 'test-password');
    await tester.pumpWidget(SiBekasApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(_nav('Toko'));
    await tester.pumpAndSettle();
    expect(find.text('Katalog sedang sibuk.'), findsOneWidget);
    unavailable = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada produk di toko kamu.'), findsOneWidget);
    await tester.tap(find.text('Perbarui'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada produk di toko kamu.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
