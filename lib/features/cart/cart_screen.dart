import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import 'cart_item_form.dart';
import 'checkout_page.dart';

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

  @override
  void initState() {
    super.initState();
    _futureCart = widget.api.cart();
  }

  void _reload() {
    setState(() {
      _futureCart = widget.api.cart();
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

  Future<void> _deleteItem(CartItemData item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text(
          '${item.product?.name ?? 'Barang ini'} akan dikeluarkan dari keranjang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _selectedIds.remove(item.id);
    await _save(
      widget.api.removeCartItem(item.id),
      'Barang dihapus dari keranjang.',
    );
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

  /// Menghapus semua barang yang dicentang, satu per satu lewat DELETE.
  Future<void> _deleteSelected(List<CartItemData> selectedItems) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang terpilih?'),
        content: Text(
          '${selectedItems.length} barang yang dicentang akan dikeluarkan dari keranjang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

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

  Widget _buildItemCard(CartItemData item) {
    final product = item.product;
    final stock = product?.stock ?? 0;
    final canDecrease = !_isSaving && product != null && item.quantity > 1;
    final canIncrease = !_isSaving && product != null && item.quantity < stock;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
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
                ProductImage(product?.imageUrl ?? '', size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product?.name ?? 'Produk tidak tersedia',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      if (product != null)
                        Text(
                          '${rupiah(product.price)} x ${item.quantity} = ${rupiah(item.total)}',
                        ),
                      if (!item.available)
                        Text(
                          item.reason,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Kurangi jumlah',
                  onPressed: canDecrease
                      ? () => _changeQuantity(item, item.quantity - 1)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Text('${item.quantity}'),
                IconButton(
                  tooltip: 'Tambah jumlah',
                  onPressed: canIncrease
                      ? () => _changeQuantity(item, item.quantity + 1)
                      : null,
                  icon: const Icon(Icons.add),
                ),
                IconButton(
                  tooltip: 'Ubah jumlah',
                  onPressed: !_isSaving && product != null && stock > 0
                      ? () => _openQuantityForm(item)
                      : null,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Hapus barang',
                  onPressed: _isSaving ? null : () => _deleteItem(item),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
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
              onPressed: _isSaving || selectedItems.isEmpty
                  ? null
                  : () => _deleteSelected(selectedItems),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus terpilih'),
            ),
          ],
        ),
        for (final item in cart.items) _buildItemCard(item),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Dipilih $selectedQuantity barang',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Subtotal sebelum ongkir',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  rupiah(selectedSubtotal),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _isSaving || selectedItems.isEmpty
                      ? null
                      : () => _openCheckout(selectedItems),
                  child: const Text('Checkout barang terpilih'),
                ),
              ],
            ),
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
        const ModuleHeader(
          'Keranjang saya.',
          'Barang pilihanmu, tersinkron dengan keranjang di website.',
        ),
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
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _isSaving ? null : _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Perbarui'),
                    ),
                  ),
                  if (_isSaving) const LinearProgressIndicator(),
                  _buildCart(snapshot.data!),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
