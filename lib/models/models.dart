class Product {
  static const conditions = {
    'new': 'Baru',
    'like_new': 'Seperti Baru',
    'good': 'Baik',
    'fair': 'Layak Pakai',
  };

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.condition,
    required this.seller,
    required this.category,
    required this.imageUrl,
    this.conditionCode = '',
    this.categoryId,
    this.brand = '',
    this.weightGrams = 500,
    this.sellerId,
  });
  final int id, price, stock, weightGrams;
  final String conditionCode, brand;
  final int? categoryId, sellerId;
  final String name, description, condition, seller, category, imageUrl;

  bool isOwnedBy(String? username) => sellerId != null && seller == username;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as int,
    name: json['name'] as String,
    description: json['description'] as String,
    price: (json['price'] as num?)?.toInt() ?? 0,
    stock: (json['stock'] as num?)?.toInt() ?? 0,
    condition: json['condition_display'] as String,
    seller: json['seller_name'] as String,
    sellerId: json['seller_id'] as int?,
    category:
        (json['category'] as Map<String, dynamic>?)?['name'] as String? ??
        'Lainnya',
    imageUrl: json['image_url'] as String? ?? '',
    conditionCode: json['condition'] as String? ?? '',
    categoryId: (json['category'] as Map<String, dynamic>?)?['id'] as int?,
    brand: json['brand'] as String? ?? '',
    weightGrams: json['weight_grams'] as int? ?? 500,
  );
}

class ProductCategory {
  const ProductCategory(this.id, this.name, this.slug);
  final int id;
  final String name, slug;
  factory ProductCategory.fromJson(Map<String, dynamic> json) =>
      ProductCategory(
        json['id'] as int,
        json['name'] as String,
        json['slug'] as String,
      );
}

class ProfileData {
  const ProfileData({
    required this.username,
    required this.email,
    required this.fullName,
    required this.faculty,
    required this.studentId,
    required this.phone,
    required this.bio,
    required this.address,
    required this.isStaff,
    this.totalOrders = 0,
    this.totalListings = 0,
    this.totalReviews = 0,
  });
  final int totalOrders, totalListings, totalReviews;
  final String username,
      email,
      fullName,
      faculty,
      studentId,
      phone,
      bio,
      address;
  final bool isStaff;
  factory ProfileData.fromJson(Map<String, dynamic> json) => ProfileData(
    username: json['username'] as String,
    email: json['email'] as String,
    fullName: json['full_name'] as String,
    faculty: json['faculty'] as String,
    studentId: json['student_id'] as String,
    phone: json['phone_number'] as String,
    bio: json['bio'] as String,
    address: json['address'] as String,
    isStaff: json['is_staff'] as bool,
    totalOrders: json['total_orders'] as int? ?? 0,
    totalListings: json['total_listings'] as int? ?? 0,
    totalReviews: json['total_reviews'] as int? ?? 0,
  );
}

class CartItemData {
  const CartItemData({
    required this.id,
    required this.product,
    required this.quantity,
    required this.total,
    required this.available,
    required this.reason,
  });
  final Product? product;
  final int id, quantity, total;
  final bool available;
  final String reason;
  factory CartItemData.fromJson(Map<String, dynamic> json) => CartItemData(
    id: json['id'] as int,
    product: json['product'] == null
        ? null
        : Product.fromJson(json['product'] as Map<String, dynamic>),
    quantity: json['quantity'] as int,
    total: json['line_total'] as int,
    available: json['available'] as bool,
    reason: json['unavailable_reason'] as String,
  );
}

class CartData {
  const CartData(this.items, this.subtotal, this.totalItems);
  final List<CartItemData> items;
  final int subtotal, totalItems;
  factory CartData.fromJson(Map<String, dynamic> json) => CartData(
    (json['items'] as List)
        .map((row) => CartItemData.fromJson(row as Map<String, dynamic>))
        .toList(),
    json['subtotal'] as int,
    json['total_items'] as int,
  );
}

enum OrderRole {
  buyer('Pembelian'),
  seller('Penjualan'),
  staff('Petugas');

  const OrderRole(this.label);
  final String label;
}

enum OrderDelivery {
  pickup('Ambil di kampus UI'),
  courier('Kirim dengan kurir');

  const OrderDelivery(this.label);
  final String label;
}

enum OrderAction {
  cancel('Batalkan pesanan'),
  ship('Tandai sudah dikirim'),
  complete('Konfirmasi penerimaan'),
  pay('Bayar dengan simulasi');

  const OrderAction(this.label);
  final String label;
}

class OrderData {
  OrderData.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      number = json['number'] as String,
      status = json['status_display'] as String,
      delivery = json['delivery_method_display'] as String,
      isCourier = json['delivery_method'] == OrderDelivery.courier.name,
      paymentStatus =
          (json['payment_status_display'] ?? json['payment_status']) as String,
      trackingNumber = json['tracking_number'] as String,
      subtotal = json['subtotal'] as int,
      shippingCost = json['shipping_cost'] as int,
      total = json['total'] as int,
      sellerSubtotal = json['seller_subtotal'] as int?,
      items = (json['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(OrderItemData.fromJson)
          .toList(),
      createdAt = DateTime.parse(json['created_at'] as String);

  final String id, number, status, delivery, paymentStatus, trackingNumber;
  final bool isCourier;
  final int subtotal, shippingCost, total;
  final int? sellerSubtotal;
  final List<OrderItemData> items;
  final DateTime createdAt;
}

class OrderItemData {
  OrderItemData.fromJson(Map<String, dynamic> json)
    : name = json['product_name'] as String,
      seller = json['seller_name'] as String,
      thumbnail = json['thumbnail'] as String,
      quantity = json['quantity'] as int,
      unitPrice = json['unit_price'] as int,
      total = json['line_total'] as int;

  final String name, seller, thumbnail;
  final int quantity, unitPrice, total;
}

class OrderDetailData extends OrderData {
  OrderDetailData.fromJson(super.json)
    : recipient = json['recipient_name'] as String? ?? '',
      phone = json['phone_number'] as String? ?? '',
      address = json['address'] as String? ?? '',
      destination = json['destination'] as String? ?? '',
      notes = json['notes'] as String? ?? '',
      shippingService = json['shipping_service'] as String? ?? '',
      shippingEta = json['shipping_etd'] as String? ?? '',
      paymentMethod = json['payment_method_display'] as String? ?? '',
      actions = OrderAction.values
          .where(
            (action) =>
                (json['allowed_actions'] as List? ?? []).contains(action.name),
          )
          .toList(),
      events = (json['events'] as List? ?? [])
          .cast<Map<String, dynamic>>()
          .map(OrderEventData.fromJson)
          .toList(),
      super.fromJson();

  final String recipient, phone, address, destination, notes;
  final String shippingService, shippingEta, paymentMethod;
  final List<OrderAction> actions;
  final List<OrderEventData> events;
}

class OrderEventData {
  OrderEventData.fromJson(Map<String, dynamic> json)
    : status = json['status_display'] as String,
      description = json['description'] as String,
      createdAt = DateTime.parse(json['created_at'] as String);

  final String status, description;
  final DateTime createdAt;
}

class SellerDashboardData {
  SellerDashboardData.fromJson(Map<String, dynamic> json)
    : activeListings = json['active_listings'] as int,
      activeOrders = json['active_orders'] as int,
      completedOrders = json['completed_orders'] as int,
      revenue = json['revenue'] as int;

  final int activeListings, activeOrders, completedOrders, revenue;
}

class CheckoutPreview {
  CheckoutPreview.fromJson(Map<String, dynamic> json)
    : token = json['checkout_token'] as String,
      subtotal = json['subtotal'] as int,
      items = (json['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(CheckoutItem.fromJson)
          .toList(),
      quotes = (json['quotes'] as List)
          .cast<Map<String, dynamic>>()
          .map(ShippingQuote.fromJson)
          .toList();

  final String token;
  final int subtotal;
  final List<CheckoutItem> items;
  final List<ShippingQuote> quotes;
}

class CheckoutItem {
  const CheckoutItem(this.name, this.quantity, this.total);

  factory CheckoutItem.fromJson(Map<String, dynamic> json) => CheckoutItem(
    json['name'] as String,
    json['quantity'] as int,
    json['line_total'] as int,
  );

  final String name;
  final int quantity, total;
}

class ShippingQuote {
  ShippingQuote.fromJson(Map<String, dynamic> json)
    : token = json['token'] as String,
      courier = json['courier'] as String,
      service = json['service'] as String,
      eta = json['etd'] as String,
      cost = json['cost'] as int;

  final String token, courier, service, eta;
  final int cost;
}

class ReviewData {
  const ReviewData({
    required this.id,
    required this.productId,
    required this.productName,
    required this.username,
    required this.rating,
    required this.comment,
    required this.edited,
  });

  final int id, productId, rating;
  final String productName, username, comment;
  final bool edited;

  factory ReviewData.fromJson(Map<String, dynamic> json) => ReviewData(
    id: json['id'] as int,
    productId: json['product_id'] as int,
    productName: json['product_name'] as String,
    username: json['username'] as String,
    rating: json['rating'] as int,
    comment: json['comment'] as String,
    edited: json['edited'] as bool,
  );
}

String rupiah(int value) =>
    'Rp ${value.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
