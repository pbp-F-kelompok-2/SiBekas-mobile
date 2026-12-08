import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sibekas_mobile/core/api_client.dart';
import 'package:sibekas_mobile/features/cart/add_to_cart_button.dart';
import 'package:sibekas_mobile/features/cart/cart_screen.dart';
import 'package:sibekas_mobile/models/models.dart';

import 'fixtures.dart';

/// Membuka CartScreen dengan akun yang sudah login dan server tiruan.
Future<List<http.Request>> pumpCart(WidgetTester tester) async {
  final requests = <http.Request>[];
  final api = ApiClient(
    client: MockClient((request) async {
      requests.add(request);
      return fixtureResponse(request);
    }),
  );
  addTearDown(api.dispose);
  await api.login('mahasiswa_ui', 'test-password');
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CartScreen(api: api, onOpenCatalog: () {}),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return requests;
}

void main() {
  testWidgets('Cart shows items from the API with everything selected', (
    tester,
  ) async {
    await pumpCart(tester);
    expect(find.text('Buku Kalkulus UI'), findsOneWidget);
    expect(find.text('penjual_ui · Baik'), findsOneWidget);
    expect(find.text('Rp 45.000'), findsOneWidget);
    expect(find.text('Stok maksimal tercapai (2 unit).'), findsOneWidget);
    expect(find.text('Subtotal (2 barang)'), findsOneWidget);
    // Subtotal dan Total sama-sama menampilkan Rp 90.000.
    expect(find.text('Rp 90.000'), findsNWidgets(2));
  });

  testWidgets('Minus button sends PATCH with the new quantity', (tester) async {
    final requests = await pumpCart(tester);
    await tester.tap(find.byTooltip('Kurangi jumlah'));
    await tester.pumpAndSettle();
    expect(requests.last.method, 'PATCH');
    expect(requests.last.url.path, '/api/v1/cart/items/7/');
    expect(jsonDecode(requests.last.body), {'quantity': 1});
    expect(find.text('Subtotal (1 barang)'), findsOneWidget);
    expect(find.text('Jumlah barang diperbarui.'), findsOneWidget);
  });

  testWidgets('Quantity form validates input before saving', (tester) async {
    final requests = await pumpCart(tester);
    await tester.tap(find.byTooltip('Ubah jumlah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '5');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Jumlah melebihi stok. Stok tersisa 2.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '1');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(requests.last.method, 'PATCH');
    expect(jsonDecode(requests.last.body), {'quantity': 1});
  });

  testWidgets('Delete asks for confirmation then sends DELETE', (tester) async {
    final requests = await pumpCart(tester);
    await tester.tap(find.byTooltip('Hapus barang'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus barang?'), findsOneWidget);
    await tester.tap(find.text('Ya, hapus'));
    await tester.pumpAndSettle();
    expect(requests.last.method, 'DELETE');
    expect(find.text('Keranjang masih kosong.'), findsOneWidget);
  });

  testWidgets('Unticking an item removes it from the summary', (tester) async {
    await pumpCart(tester);
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    expect(find.text('Subtotal (0 barang)'), findsOneWidget);
    // "Pilih semua" mencentang kembali semua barang.
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('Subtotal (2 barang)'), findsOneWidget);
  });

  testWidgets('Selected item can be checked out', (tester) async {
    final requests = await pumpCart(tester);
    await tester.ensureVisible(find.text('Lanjut ke checkout'));
    await tester.tap(find.text('Lanjut ke checkout'));
    await tester.pumpAndSettle();
    // Nama, telepon, dan titik temu terisi dari profil.
    expect(find.text('Mahasiswa UI'), findsOneWidget);
    await tester.ensureVisible(find.text('Buat pesanan'));
    await tester.tap(find.text('Buat pesanan'));
    await tester.pumpAndSettle();
    final checkout = requests.firstWhere(
      (request) => request.url.path == '/api/v1/orders/checkout/',
    );
    final body = jsonDecode(checkout.body) as Map<String, dynamic>;
    expect(body['item_ids'], [7]);
    expect(body['phone_number'], '081234567890');
    expect(
      find.text('Pesanan SB-261116-ABCD1234 berhasil dibuat.'),
      findsOneWidget,
    );
  });

  testWidgets('Delete selected removes every ticked item', (tester) async {
    final requests = await pumpCart(tester);
    await tester.tap(find.text('Hapus terpilih'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus barang terpilih?'), findsOneWidget);
    await tester.tap(find.text('Ya, hapus'));
    await tester.pumpAndSettle();
    final deletes = requests.where((request) => request.method == 'DELETE');
    expect(deletes.length, 1);
    expect(deletes.first.url.path, '/api/v1/cart/items/7/');
  });

  testWidgets('Add to cart button sends POST', (tester) async {
    final requests = <http.Request>[];
    final api = ApiClient(
      client: MockClient((request) async {
        requests.add(request);
        return fixtureResponse(request);
      }),
    );
    addTearDown(api.dispose);
    await api.login('mahasiswa_ui', 'test-password');
    final product = Product.fromJson(productJson);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    body: AddToCartButton(api: api, product: product),
                  ),
                ),
              ),
              child: const Text('Buka detail'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka detail'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke keranjang'));
    await tester.pumpAndSettle();
    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/api/v1/cart/items/');
    expect(jsonDecode(requests.last.body), {'product': 1, 'quantity': 1});
  });
}
