import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import 'cart_item_form.dart';
import '../order/checkout_page.dart';

// Warna khusus halaman keranjang, diambil dari desain.
const _deleteRed = Color(0xFFB3261E);
const _noteOlive = Color(0xFF7A6A12);
const _summaryBackground = Color(0xFFFFF6DC);
const _softBorder = Color(0xFFF3E3C8);
const _mutedText = Color(0xFF615C51);

/// Halaman keranjang: daftar barang, ubah jumlah, hapus, dan pilih barang
/// untuk checkout. Semua data berasal dari endpoint cart/ di Django.
class CartScreen extends StatefulWidget {
  const CartScreen({required this.api, required this.onOpenCatalog, super.key});
  final ApiClient api;
  final VoidCallback onOpenCatalog;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late Future<CartData> _futureCart;
  final List<int> _selectedIds = [];
  bool _isSaving = false;
  bool _hasLoadedOnce = false;

  @override
  void initState() {
    super.initState();
    _futureCart = _loadCart();
  }

  /// Mengambil keranjang dari server. Saat pertama kali dibuka, semua barang
  /// yang tersedia langsung dicentang supaya ringkasan terisi seperti desain.
  Future<CartData> _loadCart() async {
    final cart = await widget.api.cart();
    if (!_hasLoadedOnce) {
      _hasLoadedOnce = true;
      for (final item in cart.items) {
        if (item.available) {
          _selectedIds.add(item.id);
        }
      }
    }
    return cart;
  }

  void _reload() {
    setState(() {
      _futureCart = _loadCart();
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Menunggu request ubah/hapus selesai, lalu menampilkan isi keranjang
  /// terbaru yang dikirim balik oleh server.
  Future<void> _save(Future<CartData> request, String successMessage) async {
    setState(() {
      _isSaving = true;
    });
    try {
      final cart = await request;
      if (!mounted) return;
      setState(() {
        _futureCart = Future.value(cart);
      });
      _showMessage(successMessage);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _changeQuantity(CartItemData item, int newQuantity) async {
    await _save(
      widget.api.updateCartItem(item.id, newQuantity),
      'Jumlah barang diperbarui.',
    );
  }

  Future<void> _openQuantityForm(CartItemData item) async {
    final newQuantity = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (context) => CartItemFormPage(item: item)),
    );
    if (newQuantity == null || newQuantity == item.quantity) return;
    await _changeQuantity(item, newQuantity);
  }

  /// Dialog konfirmasi sebelum menghapus. Mengembalikan true kalau disetujui.
  Future<bool> _confirmDelete(String title, String message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, hapus'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _deleteItem(CartItemData item) async {
    final confirmed = await _confirmDelete(
      'Hapus barang?',
      '${item.product?.name ?? 'Barang ini'} akan dikeluarkan dari keranjang.',
    );
    if (!confirmed) return;
    _selectedIds.remove(item.id);
    await _save(
      widget.api.removeCartItem(item.id),
      'Barang dihapus dari keranjang.',
    );
  }

  /// Menghapus semua barang yang dicentang, satu per satu lewat DELETE.
  Future<void> _deleteSelected(List<CartItemData> selectedItems) async {
    final confirmed = await _confirmDelete(
      'Hapus barang terpilih?',
      '${selectedItems.length} barang yang dicentang akan dikeluarkan dari keranjang.',
    );
    if (!confirmed) return;

    setState(() {
      _isSaving = true;
    });
    try {
      for (final item in selectedItems) {
        await widget.api.removeCartItem(item.id);
      }
      if (!mounted) return;
      _selectedIds.clear();
      _showMessage('Barang terpilih dihapus dari keranjang.');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        _reload();
      }
    }
  }

  Future<void> _openCheckout(List<CartItemData> selectedItems) async {
    final orderNumber = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CheckoutPage(api: widget.api, items: selectedItems),
      ),
    );
    if (!mounted || orderNumber == null) return;
    _selectedIds.clear();
    _showMessage('Pesanan $orderNumber berhasil dibuat.');
    _reload();
  }

  void _toggleSelected(CartItemData item, bool? checked) {
    setState(() {
      if (checked == true) {
        _selectedIds.add(item.id);
      } else {
        _selectedIds.remove(item.id);
      }
    });
  }

  /// Mencentang atau melepas semua barang yang masih tersedia.
  void _toggleSelectAll(CartData cart, bool? checked) {
    setState(() {
      _selectedIds.clear();
      if (checked == true) {
        for (final item in cart.items) {
          if (item.available) {
            _selectedIds.add(item.id);
          }
        }
      }
    });
  }

  /// Judul halaman: label kuning, judul besar, dan penjelasan singkat.
  Widget _buildPageHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: sun,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'KERANJANG',
              style: TextStyle(
                color: forest,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Keranjang belanja',
            style: TextStyle(
              color: forest,
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Periksa kembali barang pilihanmu sebelum lanjut ke pembayaran.',
            style: TextStyle(color: _mutedText, fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }

  /// Tombol kurang, angka jumlah, dan tombol tambah dalam satu kotak membulat.
  Widget _buildQuantityStepper(CartItemData item) {
    final product = item.product;
    final stock = product?.stock ?? 0;
    final canDecrease = !_isSaving && product != null && item.quantity > 1;
    final canIncrease = !_isSaving && product != null && item.quantity < stock;
    final canEdit = !_isSaving && product != null && stock > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _softBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Kurangi jumlah',
            visualDensity: VisualDensity.compact,
            onPressed: canDecrease
                ? () => _changeQuantity(item, item.quantity - 1)
                : null,
            icon: const Icon(Icons.remove, size: 18),
          ),
          Tooltip(
            message: 'Ubah jumlah',
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(36, 36),
                padding: EdgeInsets.zero,
                foregroundColor: Colors.black87,
              ),
              onPressed: canEdit ? () => _openQuantityForm(item) : null,
              child: Text(
                '${item.quantity}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tambah jumlah',
            visualDensity: VisualDensity.compact,
            onPressed: canIncrease
                ? () => _changeQuantity(item, item.quantity + 1)
                : null,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(CartItemData item) {
    final product = item.product;
    final stock = product?.stock ?? 0;

    // Catatan di bawah kartu: alasan tidak tersedia, atau stok sudah maksimal.
    String note = '';
    Color noteColor = _noteOlive;
    if (!item.available) {
      note = item.reason;
      noteColor = _deleteRed;
    } else if (item.quantity >= stock) {
      note = 'Stok maksimal tercapai ($stock unit).';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _selectedIds.contains(item.id),
                  onChanged: item.available && !_isSaving
                      ? (checked) => _toggleSelected(item, checked)
                      : null,
                ),
                ProductImage(product?.imageUrl ?? '', size: 84),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product?.name ?? 'Produk tidak tersedia',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                      if (product != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${product.seller} · ${product.condition}',
                          style: const TextStyle(
                            color: _mutedText,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rupiah(product.price),
                          style: const TextStyle(
                            color: forest,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Row(
                children: [
                  _buildQuantityStepper(item),
                  const Spacer(),
                  Tooltip(
                    message: 'Hapus barang',
                    child: TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: _deleteRed),
                      onPressed: _isSaving ? null : () => _deleteItem(item),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text(
                        'Hapus',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 10, top: 4),
                child: Text(
                  note,
                  style: TextStyle(color: noteColor, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Satu baris di kotak ringkasan: keterangan di kiri, nilai di kanan.
  Widget _buildSummaryRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 18 : 15,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }

  Widget _buildCart(CartData cart) {
    if (cart.items.isEmpty) {
      return MessagePanel(
        'Keranjang masih kosong.',
        action: FilledButton(
          onPressed: widget.onOpenCatalog,
          child: const Text('Lihat katalog'),
        ),
      );
    }

    // Hitung barang yang dicentang: daftar item, jumlah barang, dan subtotalnya.
    final List<CartItemData> selectedItems = [];
    int availableCount = 0;
    int selectedQuantity = 0;
    int selectedSubtotal = 0;
    for (final item in cart.items) {
      if (item.available) {
        availableCount += 1;
      }
      if (_selectedIds.contains(item.id) && item.available) {
        selectedItems.add(item);
        selectedQuantity += item.quantity;
        selectedSubtotal += item.total;
      }
    }
    final allSelected =
        availableCount > 0 && selectedItems.length == availableCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Checkbox(
              value: allSelected,
              onChanged: availableCount > 0 && !_isSaving
                  ? (checked) => _toggleSelectAll(cart, checked)
                  : null,
            ),
            const Expanded(child: Text('Pilih semua')),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: _deleteRed),
              onPressed: _isSaving || selectedItems.isEmpty
                  ? null
                  : () => _deleteSelected(selectedItems),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Hapus terpilih'),
            ),
          ],
        ),
        for (final item in cart.items) _buildItemCard(item),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _summaryBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _softBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Ringkasan',
                style: TextStyle(
                  color: forest,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              _buildSummaryRow(
                'Subtotal ($selectedQuantity barang)',
                rupiah(selectedSubtotal),
              ),
              _buildSummaryRow('Ongkos kirim', 'Dihitung di checkout'),
              const Divider(color: _softBorder),
              _buildSummaryRow('Total', rupiah(selectedSubtotal), bold: true),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _isSaving || selectedItems.isEmpty
                    ? null
                    : () => _openCheckout(selectedItems),
                child: const Text('Lanjut ke checkout'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPageHeader(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FutureBuilder<CartData>(
            future: _futureCart,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return MessagePanel(
                  snapshot.error.toString(),
                  icon: Icons.wifi_off_rounded,
                  action: FilledButton(
                    onPressed: _reload,
                    child: const Text('Coba lagi'),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isSaving) const LinearProgressIndicator(),
                  _buildCart(snapshot.data!),
                  Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      onPressed: _isSaving ? null : _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Perbarui keranjang'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
