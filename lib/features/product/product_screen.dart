import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import '../cart/add_to_cart_button.dart';
import 'product_form_screen.dart';
import 'favorite_button.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({required this.api, super.key});
  final ApiClient api;
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  final _search = TextEditingController();
  String _query = '';
  String _category = '', _condition = '';
  List<ProductCategory> _categories = [];
  int _version = 0;

  @override
  void initState() {
    super.initState();
    widget.api
        .categories()
        .then((value) {
          if (mounted) setState(() => _categories = value);
        })
        .catchError((_) {});
  }

  void _reload(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    setState(() => _version++);
  }

  Future<void> _openForm([Product? product]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(
          api: widget.api,
          categories: _categories,
          product: product,
        ),
      ),
    );
    if (saved == true && mounted) _reload('Produk berhasil disimpan.');
  }

  Future<void> _delete(Product product) async {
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
      if (mounted) _reload('Produk berhasil dihapus.');
    } on ApiException catch (error) {
      if (mounted) _reload(error.message);
    }
  }

  Widget _filter(
    String label,
    Map<String, String> options,
    void Function(String) onChanged,
  ) => Expanded(
    child: DropdownButtonFormField<String>(
      initialValue: '',
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final entry in {'': 'Semua', ...options}.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: (value) => setState(() => onChanged(value ?? '')),
    ),
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _showProduct(Product product) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(child: ProductImage(product.imageUrl, size: 180)),
          const SizedBox(height: 20),
          Text(product.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            rupiah(product.price),
            style: const TextStyle(
              color: forest,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${product.category} • ${product.condition} • Stok ${product.stock}',
          ),
          const SizedBox(height: 8),
          Text('Dijual oleh ${product.seller}'),
          const SizedBox(height: 16),
          Text(product.description),
          const SizedBox(height: 24),
          FavoriteButton(api: widget.api, product: product),
          const SizedBox(height: 16),
          if (product.seller == widget.api.username)
            Row(
              children: [
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _delete(product);
                  },
                  child: const Text('Hapus'),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _openForm(product);
                  },
                  child: const Text('Ubah'),
                ),
              ],
            )
          else
            AddToCartButton(api: widget.api, product: product),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ModuleHeader(
        'Temukan barangmu.',
        'Lebih hemat untukmu, lebih baik untuk bumi. Jelajahi barang preloved dari komunitas UI.',
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (value) => setState(() => _query = value.trim()),
          decoration: InputDecoration(
            hintText: 'Cari buku, barang kos, dan lainnya...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Cari produk',
              onPressed: () => setState(() => _query = _search.text.trim()),
              icon: const Icon(Icons.arrow_forward),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Row(
          children: [
            _filter('Kategori', {
              for (final c in _categories) c.slug: c.name,
            }, (value) => _category = value),
            const SizedBox(width: 12),
            _filter('Kondisi', productConditions, (v) => _condition = v),
            if (widget.api.isLoggedIn) ...[
              const SizedBox(width: 12),
              IconButton.filled(
                tooltip: 'Jual barang',
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add),
              ),
            ],
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: PagedList<Product>(
          key: ValueKey('$_query|$_category|$_condition|$_version'),
          load: (page) => widget.api.page(
            'products/',
            Product.fromJson,
            page: page,
            query: {
              if (_query.isNotEmpty) 'q': _query,
              if (_category.isNotEmpty) 'category': _category,
              if (_condition.isNotEmpty) 'condition': _condition,
            },
          ),
          emptyMessage:
              'Belum ada barang yang cocok. Coba kata pencarian lain.',
          itemBuilder: (product) => Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _showProduct(product),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProductImage(product.imageUrl),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.category.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              color: forest,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            rupiah(product.price),
                            style: const TextStyle(
                              color: forest,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            product.stock == 0
                                ? 'Sudah terjual'
                                : product.condition,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
