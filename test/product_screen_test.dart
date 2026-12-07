import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sibekas_mobile/core/api_client.dart';
import 'package:sibekas_mobile/features/product/product_screen.dart';
import 'fixtures.dart';

void main() {
  testWidgets('Penjual bisa tambah dan hapus produk', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final methods = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        methods.add(request.method);
        if (request.method == 'DELETE') return http.Response('', 204);
        if (request.url.path == '/api/v1/products/') {
          return jsonResponse(
            paginated([
              {...productJson, 'seller_name': 'mahasiswa_ui'},
            ]),
          );
        }
        return fixtureResponse(request);
      }),
    );
    addTearDown(api.dispose);
    await api.login('mahasiswa_ui', 'test-password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: ProductScreen(api: api)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Jual barang'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama produk'),
      'Kipas',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Deskripsi'),
      'Dingin',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga (Rp)'),
      '75000',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(methods, contains('POST'));

    await tester.tap(find.text('Buku Kalkulus UI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(methods, contains('DELETE'));
  });
}
