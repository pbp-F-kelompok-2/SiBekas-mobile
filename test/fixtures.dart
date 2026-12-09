import 'dart:convert';
import 'package:http/http.dart' as http;

const productJson = {
  'id': 1,
  'name': 'Buku Kalkulus UI',
  'description': 'Buku kuliah layak pakai.',
  'price': 45000,
  'stock': 2,
  'condition_display': 'Baik',
  'seller_name': 'penjual_ui',
  'category': {'name': 'Buku'},
  'image_url': '',
};
const profileJson = {
  'username': 'mahasiswa_ui',
  'email': 'mahasiswa@ui.ac.id',
  'full_name': 'Mahasiswa UI',
  'faculty': 'Fasilkom',
  'student_id': '2500000000',
  'phone_number': '081234567890',
  'bio': 'Suka barang preloved.',
  'address': 'Depok',
  'is_staff': false,
};
const orderJson = {
  'id': '9db38949-36e0-42a8-a78f-9fe780c8816b',
  'number': 'SB-261116-ABCD1234',
  'status': 'processing',
  'status_display': 'Diproses',
  'delivery_method': 'pickup',
  'delivery_method_display': 'Ambil di kampus UI',
  'subtotal': 45000,
  'shipping_cost': 0,
  'total': 45000,
  'payment_status': 'unpaid',
  'tracking_number': '',
  'created_at': '2026-11-16T12:00:00Z',
  'items': [
    {
      'product_name': 'Buku Kalkulus UI',
      'seller_name': 'penjual_ui',
      'thumbnail': '',
      'quantity': 1,
      'unit_price': 45000,
      'line_total': 45000,
    },
  ],
};

/// Isi keranjang dengan satu barang (id item 7) sejumlah [quantity].
Map<String, Object?> cartJson(int quantity) => {
  'items': [
    {
      'id': 7,
      'product': productJson,
      'quantity': quantity,
      'line_total': 45000 * quantity,
      'available': true,
      'unavailable_reason': '',
    },
  ],
  'subtotal': 45000 * quantity,
  'total_items': quantity,
};

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
Map<String, Object?> paginated(List<Object> items, {String? next}) => {
  'count': items.length,
  'next': next,
  'previous': null,
  'results': items,
};
http.Response fixtureResponse(http.Request request) {
  switch (request.url.path) {
    case '/api/v1/auth/login/':
      return jsonResponse({'token': 'test-token', 'profile': profileJson});
    case '/api/v1/auth/logout/':
      return http.Response('', 204);
    case '/api/v1/products/':
      return jsonResponse(paginated([productJson]));
    case '/api/v1/profile/':
      return jsonResponse(profileJson);
    case '/api/v1/profile/favorites/':
      return jsonResponse(paginated([productJson]));
    case '/api/v1/cart/':
      return jsonResponse(cartJson(2));
    case '/api/v1/cart/items/':
      return jsonResponse(cartJson(2), 201);
    case '/api/v1/cart/items/7/':
      if (request.method == 'DELETE') {
        return jsonResponse({'items': [], 'subtotal': 0, 'total_items': 0});
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return jsonResponse(cartJson(body['quantity'] as int));
    case '/api/v1/orders/checkout/preview/':
      return jsonResponse({
        'checkout_token': 'preview-token',
        'subtotal': 90000,
        'items': [
          {'name': 'Buku Kalkulus UI', 'quantity': 2, 'line_total': 90000},
        ],
        'quotes': [],
      });
    case '/api/v1/orders/checkout/':
      return jsonResponse(orderJson, 201);
    case '/api/v1/orders/':
      return jsonResponse(paginated([orderJson]));
    case '/api/v1/reviews/':
      return jsonResponse(
        paginated([
          {
            'id': 1,
            'product_id': 7,
            'product_name': 'Buku Kalkulus UI',
            'username': 'pembeli_ui',
            'rating': 5,
            'comment': 'Bukunya terawat dan sesuai deskripsi.',
            'edited': false,
          },
        ]),
      );
    default:
      return jsonResponse({'detail': 'Tidak ditemukan.'}, 404);
  }
}
