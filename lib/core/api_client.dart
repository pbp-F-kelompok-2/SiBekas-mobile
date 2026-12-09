import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class ApiException implements Exception {
  const ApiException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiPage<T> {
  const ApiPage(this.items, this.hasNext);
  final List<T> items;
  final bool hasNext;
}

/// Shared HTTP client. Login credentials and token are only kept in memory.
class ApiClient extends ChangeNotifier {
  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl =
          (baseUrl ??
                  const String.fromEnvironment(
                    'API_BASE_URL',
                    defaultValue:
                        'https://faris-salman-sibekas.pws.cs.ui.ac.id/api/v1/',
                  ))
              .replaceFirst(RegExp(r'/*$'), '/');
  final http.Client _client;
  final String baseUrl;
  String? _token;
  String? username;
  bool get isLoggedIn => _token != null;

  /// Jumlah barang di keranjang, ditampilkan sebagai angka di header dan navbar.
  int cartCount = 0;

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _request('GET', path, query: query);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) => _request('POST', path, body: body);

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) => _request('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _request('DELETE', path);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (_token != null) request.headers['Authorization'] = 'Token $_token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 204) return {};
      if (response.statusCode == 401 && _token != null) {
        _token = null;
        username = null;
        cartCount = 0;
        notifyListeners();
      }
      Map<String, dynamic> data;
      try {
        data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      } on FormatException {
        throw ApiException(
          'Server tidak mengirim JSON. Periksa alamat API.',
          response.statusCode,
        );
      } on TypeError {
        throw const ApiException('Format respons API tidak sesuai.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          _errorMessage(data, response.statusCode),
          response.statusCode,
        );
      }
      return data;
    } on TimeoutException {
      throw const ApiException('Koneksi terlalu lama. Coba lagi.');
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung. Periksa internet dan alamat server.',
      );
    }
  }

  /// Mengubah error DRF ({"detail": ...} atau {"field": ["pesan"]}) jadi teks.
  String _errorMessage(Map<String, dynamic> data, int status) {
    if (data['detail'] != null) return data['detail'].toString();
    if (data.isEmpty) return 'Permintaan gagal ($status).';
    return data.values
        .expand((v) => v is List ? v : [v])
        .map((v) => v.toString())
        .join('\n');
  }

  void _startSession(Map<String, dynamic> data) {
    _token = data['token'] as String;
    username = (data['profile'] as Map<String, dynamic>)['username'] as String;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    final data = await _request(
      'POST',
      'auth/login/',
      body: {'username': username.trim(), 'password': password},
    );
    _startSession(data);
    await refreshCartCount();
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final data = await _request(
      'POST',
      'auth/register/',
      body: {
        'username': username.trim(),
        'email': email.trim(),
        'password1': password,
        'password2': confirmPassword,
      },
    );
    _startSession(data);
    await refreshCartCount();
  }

  Future<void> logout() async {
    await _request('POST', 'auth/logout/');
    _token = null;
    username = null;
    cartCount = 0;
    notifyListeners();
  }

  Future<ApiPage<T>> page<T>(
    String path,
    T Function(Map<String, dynamic>) parse, {
    int page = 1,
    Map<String, String> query = const {},
  }) async {
    final data = await get(path, query: {...query, 'page': '$page'});
    return ApiPage(
      (data['results'] as List)
          .map((row) => parse(row as Map<String, dynamic>))
          .toList(),
      data['next'] != null,
    );
  }

  Future<ProfileData> profile() async =>
      ProfileData.fromJson(await get('profile/'));

  Future<ProfileData> updateProfile(Map<String, String> fields) async =>
      ProfileData.fromJson(await _request('PATCH', 'profile/', body: fields));
  Future<void> addFavorite(int productId) async {
    await _request('POST', 'profile/favorites/$productId/');
  }

  Future<void> removeFavorite(int productId) async {
    await _request('DELETE', 'profile/favorites/$productId/');
  }

  Future<void> deleteAccount() async {
    await _request('DELETE', 'profile/account/');
    _token = null;
    username = null;
    cartCount = 0;
    notifyListeners();
  }

  /// GET cart/ : mengambil isi keranjang.
  Future<CartData> cart() async {
    final cart = CartData.fromJson(await get('cart/'));
    _updateCartCount(cart);
    return cart;
  }

  /// Menyimpan jumlah barang terbaru dan memberi tahu widget yang menampilkannya.
  void _updateCartCount(CartData cart) {
    if (cartCount != cart.totalItems) {
      cartCount = cart.totalItems;
      notifyListeners();
    }
  }

  /// Dipanggil setelah login atau checkout supaya angka keranjang ikut benar.
  Future<void> refreshCartCount() async {
    try {
      await cart();
    } on ApiException {
      // Angka keranjang bukan hal penting; biarkan nilai lama kalau gagal.
    }
  }

  Future<List<ProductCategory>> categories() async {
    final result = <ProductCategory>[];
    var pageNumber = 0;
    ApiPage<ProductCategory> data;
    do {
      pageNumber++;
      data = await page(
        'categories/',
        ProductCategory.fromJson,
        page: pageNumber,
      );
      result.addAll(data.items);
    } while (data.hasNext);
    return result;
  }

  Future<void> saveProduct(int? id, Map<String, dynamic> body) => id == null
      ? _request('POST', 'products/', body: body)
      : _request('PATCH', 'products/$id/', body: body);

  Future<void> deleteProduct(int id) => _request('DELETE', 'products/$id/');

  // ----- Modul Review (Alfan) -----

  /// GET reviews/eligible/ : produk yang boleh diberi ulasan.
  Future<List<Map<String, dynamic>>> eligibleReviewProducts() async {
    final data = await get('reviews/eligible/');
    return List<Map<String, dynamic>>.from(
      data['results'] ?? data['products'] ?? [],
    );
  }

  /// POST reviews/ : membuat ulasan baru.
  Future<void> createReview({
    required int productId,
    required int rating,
    required String comment,
  }) async {
    await post(
      'reviews/create/',
      body: {'product_id': productId, 'rating': rating, 'comment': comment},
    );
  }

  /// PATCH reviews/{id}/ : mengedit ulasan.
  Future<void> updateReview({
    required int reviewId,
    required int rating,
    required String comment,
  }) async {
    await patch(
      'reviews/$reviewId/',
      body: {'rating': rating, 'comment': comment},
    );
  }

  /// DELETE reviews/{id}/ : menghapus ulasan.
  Future<void> deleteReview(int reviewId) async {
    await delete('reviews/$reviewId/');
  }

  // ----- Modul Cart (Rheza) -----

  /// POST cart/items/ : menambah barang ke keranjang.
  Future<CartData> addToCart(int productId, int quantity) async {
    final data = await _request(
      'POST',
      'cart/items/',
      body: {'product': productId, 'quantity': quantity},
    );
    final cart = CartData.fromJson(data);
    _updateCartCount(cart);
    return cart;
  }

  /// PATCH cart/items/{id}/ : mengubah jumlah satu barang.
  Future<CartData> updateCartItem(int itemId, int quantity) async {
    final data = await _request(
      'PATCH',
      'cart/items/$itemId/',
      body: {'quantity': quantity},
    );
    final cart = CartData.fromJson(data);
    _updateCartCount(cart);
    return cart;
  }

  /// DELETE cart/items/{id}/ : menghapus satu barang dari keranjang.
  Future<CartData> removeCartItem(int itemId) async {
    final data = await _request('DELETE', 'cart/items/$itemId/');
    final cart = CartData.fromJson(data);
    _updateCartCount(cart);
    return cart;
  }

  /// POST orders/checkout/ : membuat pesanan dari barang keranjang terpilih.
  Future<OrderData> checkout({
    required List<int> itemIds,
    required String recipientName,
    required String phoneNumber,
    required String address,
    required String notes,
  }) async {
    final data = await _request(
      'POST',
      'orders/checkout/',
      body: {
        'item_ids': itemIds,
        'recipient_name': recipientName,
        'phone_number': phoneNumber,
        'address': address,
        'notes': notes,
      },
    );
    return OrderData.fromJson(data);
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
