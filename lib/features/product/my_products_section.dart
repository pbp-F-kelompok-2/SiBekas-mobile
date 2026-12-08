import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import 'product_form_screen.dart';

class MyProductsSection extends StatefulWidget {
  const MyProductsSection({required this.api, super.key});
  final ApiClient api;
  @override
  State<MyProductsSection> createState() => _MyProductsSectionState();
}

class _MyProductsSectionState extends State<MyProductsSection> {
  int _version = 0;

  Future<List<Product>> _load() async {
    final mine = <Product>[];
    var page = 1;
    while (true) {
      final result = await widget.api.page<Product>(
        'products/',
        Product.fromJson,
        page: page,
      );
      mine.addAll(
        result.items.where((item) => item.seller == widget.api.username),
      );
      if (!result.hasNext) break;
      page++;
    }
    return mine;
  }

  Future<void> _openForm([Product? product]) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final categories = await widget.api.categories();
      if (!mounted) return;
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
      if (saved == true && mounted) setState(() => _version++);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _delete(Product product) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${product.name}?'),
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
    if (yes != true) return;
    try {
      await widget.api.deleteProduct(product.id);
      if (mounted) setState(() => _version++);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  String _rupiah(int value) => value.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );

  Widget _empty() => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: cream,
            child: Icon(Icons.add, color: forest),
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada produk yang dijual',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text('Mulai jual barang preloved kamu di SiBekas!'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => _openForm(),
              child: const Text('Jual produk pertama'),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _card(Product product) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              product.imageUrl,
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 72,
                height: 72,
                child: Icon(Icons.image_not_supported_outlined),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rp ${_rupiah(product.price)}',
                  style: const TextStyle(
                    color: forest,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text('${product.condition} • Stok ${product.stock}'),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Ubah',
                onPressed: () => _openForm(product),
                icon: const Icon(Icons.edit_outlined, color: forest),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: () => _delete(product),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFFCB2B),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'TOKO SAYA',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'Produk yang saya jual',
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: forest,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 4),
      const Text('Kelola barang yang kamu tawarkan di SiBekas.'),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah produk'),
      ),
      const SizedBox(height: 8),
      RemoteContent<List<Product>>(
        key: ValueKey(_version),
        load: _load,
        builder: (products) => products.isEmpty
            ? _empty()
            : Column(children: [for (final p in products) _card(p)]),
      ),
    ],
  );
}
