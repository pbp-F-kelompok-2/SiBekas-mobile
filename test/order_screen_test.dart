import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sibekas_mobile/core/api_client.dart';
import 'package:sibekas_mobile/core/theme.dart';
import 'package:sibekas_mobile/features/order/checkout_page.dart';
import 'package:sibekas_mobile/features/order/order_screen.dart';
import 'package:sibekas_mobile/models/models.dart';

import 'fixtures.dart';

void main() {
  testWidgets('Courier checkout uses a rate for the current postal code', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Map<String, dynamic>? submitted;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/checkout/preview/')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final postalCode = body['destination_postal_code'];
          return jsonResponse({
            'checkout_token': 'checkout-$postalCode',
            'subtotal': 90000,
            'items': [
              {'name': 'Buku Kalkulus UI', 'quantity': 2, 'line_total': 90000},
            ],
            'quotes': [
              if (postalCode != null)
                {
                  'token': 'rate-$postalCode',
                  'courier': 'J&T',
                  'service': 'Reguler',
                  'cost': 12000,
                  'etd': '2 hari',
                },
            ],
          });
        }
        if (request.url.path.endsWith('/checkout/')) {
          submitted = jsonDecode(request.body) as Map<String, dynamic>;
        }
        return fixtureResponse(request);
      }),
    );
    addTearDown(api.dispose);
    await api.login('mahasiswa_ui', 'test-password');
    final cart = CartData.fromJson(cartJson(2));
    String? orderNumber;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                orderNumber = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CheckoutPage(api: api, items: cart.items),
                  ),
                );
              },
              child: const Text('Buka checkout'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka checkout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil di kampus UI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim dengan kurir').last);
    await tester.pumpAndSettle();
    final postalCode = find.widgetWithText(TextFormField, 'Kode pos tujuan');
    await tester.ensureVisible(postalCode);
    await tester.enterText(postalCode, '16424');

    Future<void> pickRate() async {
      final calculate = find.text('Hitung ongkir');
      await tester.ensureVisible(calculate);
      await tester.tap(calculate);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Layanan kurir'));
      await tester.tap(find.text('Layanan kurir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('J&T Reguler · Rp 12.000').last);
      await tester.pumpAndSettle();
    }

    await pickRate();
    expect(find.text('Rp 102.000'), findsOneWidget);
    await tester.ensureVisible(postalCode);
    await tester.enterText(postalCode, '10110');
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, 'Buat pesanan');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(find.text('Rp 102.000'), findsNothing);
    await pickRate();
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(submitted, containsPair('item_ids', [7]));
    expect(submitted, containsPair('delivery_method', 'courier'));
    expect(submitted, containsPair('checkout_token', 'checkout-10110'));
    expect(submitted, containsPair('quote_token', 'rate-10110'));
    expect(orderNumber, orderJson['number']);
  });

  testWidgets('Staff can open campus queue and mark a pickup ready', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final actionRequests = <http.Request>[];
    var shipped = false;
    final api = ApiClient(
      client: MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/auth/login/')) {
          return jsonResponse({
            'token': 'staff-test-token',
            'profile': {...profileJson, 'is_staff': true},
          });
        }
        if (path.endsWith('/actions/')) {
          actionRequests.add(request);
          shipped = true;
        }
        final data = {
          ...orderJson,
          'recipient_name': 'Penerima kampus',
          'address': 'Kantin UI',
          'allowed_actions': shipped ? [] : ['ship'],
          'status_display': shipped ? 'Siap diambil' : 'Diproses',
        };
        if (path.contains('/orders/${orderJson['id']}/')) {
          return jsonResponse(data);
        }
        if (request.url.queryParameters['role'] == 'staff') {
          expect(request.url.queryParameters['status'], 'active');
          return jsonResponse(paginated([data]));
        }
        return fixtureResponse(request);
      }),
    );
    addTearDown(api.dispose);
    await api.login('petugas', 'test-password');
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: SingleChildScrollView(child: OrderScreen(api: api)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Petugas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(orderJson['number'] as String));
    await tester.pumpAndSettle();
    expect(find.text('Penerima kampus'), findsOneWidget);
    final action = find.text('Tandai siap diambil');
    await tester.scrollUntilVisible(
      action,
      280,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();
    expect(actionRequests.single.url.queryParameters['role'], 'staff');
    expect(
      jsonDecode(actionRequests.single.body),
      containsPair('action', 'ship'),
    );
    expect(find.text('Status pesanan diperbarui.'), findsOneWidget);
    expect(action, findsNothing);
  });
}
