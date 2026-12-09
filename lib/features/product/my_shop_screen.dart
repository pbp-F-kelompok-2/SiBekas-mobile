import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import 'product_form_screen.dart';

class MyShopScreen extends StatefulWidget {
  const MyShopScreen({required this.api, super.key});
  final ApiClient api;

  @override
  State<MyShopScreen> createState() => _MyShopScreenState();
}

class _MyShopScreenState extends State<MyShopScreen> {
  int _version = 0;
  bool _busy = false;

  Future<List<Product>> _loadProducts() async {
    final username = widget.api.username;
    if (username == null) return [];

    final owned = <int, Product>{};
    for (var page = 1; ; page++) {
      final result = await widget.api.page(
        'products/',
        Product.fromJson,
        page: page,
      );
      if (!mounted || widget.api.username != username) return [];

      for (final product in result.items) {
        if (product.isOwnedBy(username)) owned[product.id] = product;
      }
      if (!result.hasNext) return owned.values.toList();
    }
  }

  Future<void> _openForm([Product? product]) async {
    if (_busy || !widget.api.isLoggedIn) return;
    setState(() => _busy = true);
    try {
      final categories = await widget.api.categories();
      if (!mounted || !widget.api.isLoggedIn) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => ProductFormScreen(
            api: widget.api,
            categories: categories,
            product: product,
          ),
        ),
      );
      if (saved == true && mounted) {
        _reload(
          product == null
              ? 'Produk berhasil ditambahkan.'
              : 'Produk berhasil diperbarui.',
        );
      }
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Product product) async {
    if (_busy || !widget.api.isLoggedIn) return;
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Hapus ${product.name}?'),
          content: const Text('Listing ini akan dihapus dari katalog.'),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted || !widget.api.isLoggedIn) return;
      await widget.api.deleteProduct(product.id);
      if (mounted) _reload('Produk berhasil dihapus.');
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _reload(String message) {
    setState(() => _version++);
    _showMessage(message);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Toko Saya',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: forest,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: _busy ? null : () => _openForm(),
            icon: const Icon(Icons.add),
            label: const Text('Tambah produk'),
          ),
        ),
        RemoteContent<List<Product>>(
          key: ValueKey(_version),
          load: _loadProducts,
          builder: (products) => products.isEmpty
              ? const Card(
                  child: MessagePanel(
                    'Belum ada produk di toko kamu.',
                    icon: Icons.storefront_outlined,
                  ),
                )
              : Column(
                  children: [
                    for (final product in products) _buildProductCard(product),
                  ],
                ),
        ),
      ],
    ),
  );

  Widget _buildProductCard(Product product) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ProductImage(product.imageUrl, size: 64),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  rupiah(product.price),
                  style: const TextStyle(
                    color: forest,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(product.condition),
                Text(
                  product.stock == 0 ? 'Stok habis' : 'Stok ${product.stock}',
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Ubah produk',
                onPressed: _busy ? null : () => _openForm(product),
                icon: const Icon(Icons.edit_outlined, color: forest),
              ),
              IconButton(
                tooltip: 'Hapus produk',
                onPressed: _busy ? null : () => _delete(product),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
