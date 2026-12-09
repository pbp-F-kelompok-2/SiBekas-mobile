import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import '../cart/add_to_cart_button.dart';
import 'favorite_button.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({required this.api, required this.onOpenShop, super.key});
  final ApiClient api;
  final VoidCallback onOpenShop;
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  final _search = TextEditingController();
  String _query = '';
  String _category = '';
  String _condition = '';
  String _sort = '';
  String _date = '';
  String _minPrice = '';
  String _maxPrice = '';
  List<ProductCategory> _categories = [];

  List<Product> _items = [];
  Set<int> _favoriteIds = {};
  final Set<int> _togglingFavorites = {};
  int _page = 1;
  bool _loading = true;
  bool _hasNext = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.api
        .categories()
        .then((value) {
          if (mounted) setState(() => _categories = value);
        })
        .catchError((_) {});
    _loadFavorites();
    _loadPage(1);
  }

  Future<void> _loadFavorites() async {
    if (!mounted || !widget.api.isLoggedIn) return;
    try {
      final ids = <int>{};
      var page = 1;
      while (true) {
        final result = await widget.api.page<Product>(
          'profile/favorites/',
          Product.fromJson,
          page: page,
        );
        for (final item in result.items) {
          ids.add(item.id);
        }
        if (!result.hasNext) break;
        page++;
      }
      if (mounted) setState(() => _favoriteIds = ids);
    } catch (_) {}
  }

  Future<void> _toggleFavorite(Product product) async {
    if (!widget.api.isLoggedIn) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan masuk untuk menambah favorit.')),
      );
      return;
    }
    if (_togglingFavorites.contains(product.id)) return;

    final isFav = _favoriteIds.contains(product.id);
    setState(() => _togglingFavorites.add(product.id));

    try {
      if (isFav) {
        await widget.api.removeFavorite(product.id);
        if (mounted) setState(() => _favoriteIds.remove(product.id));
      } else {
        await widget.api.addFavorite(product.id);
        if (mounted) setState(() => _favoriteIds.add(product.id));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _togglingFavorites.remove(product.id));
    }
  }

  Future<void> _loadPage(int page) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final queryParams = <String, String>{};
      if (_query.isNotEmpty) queryParams['q'] = _query;
      if (_category.isNotEmpty) queryParams['category'] = _category;
      if (_condition.isNotEmpty) queryParams['condition'] = _condition;
      if (_sort.isNotEmpty) queryParams['sort'] = _sort;
      if (_date.isNotEmpty) queryParams['date'] = _date;
      if (_minPrice.isNotEmpty) queryParams['min_price'] = _minPrice;
      if (_maxPrice.isNotEmpty) queryParams['max_price'] = _maxPrice;
      final data = await widget.api.page(
        'products/',
        Product.fromJson,
        page: page,
        query: queryParams,
      );
      if (!mounted) return;
      setState(() {
        _items = data.items;
        _page = page;
        _hasNext = data.hasNext;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openFilterSheet() {
    String tempCat = _category;
    String tempCond = _condition;
    String tempSort = _sort;
    String tempDate = _date;
    String tempMin = _minPrice;
    String tempMax = _maxPrice;

    final catItems = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: '', child: Text('Semua Kategori')),
      for (final c in _categories)
        DropdownMenuItem(value: c.slug, child: Text(c.name)),
    ];

    final condItems = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: '', child: Text('Semua Kondisi')),
      for (final entry in Product.conditions.entries)
        DropdownMenuItem(value: entry.key, child: Text(entry.value)),
    ];

    const priceItems = <DropdownMenuItem<String>>[
      DropdownMenuItem(value: '', child: Text('Semua')),
      DropdownMenuItem(value: 'price_asc', child: Text('Harga Terendah')),
      DropdownMenuItem(value: 'price_desc', child: Text('Harga Tertinggi')),
    ];

    const dateItems = <DropdownMenuItem<String>>[
      DropdownMenuItem(value: '', child: Text('Semua')),
      DropdownMenuItem(value: 'newest', child: Text('Terbaru')),
      DropdownMenuItem(value: 'oldest', child: Text('Terlama')),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            24 +
                MediaQuery.of(context).viewInsets.bottom +
                MediaQuery.of(context).viewPadding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Filter Barang',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: forest,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: tempCat,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: catItems,
                onChanged: (v) => setModalState(() => tempCat = v ?? ''),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: tempCond,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kondisi'),
                items: condItems,
                onChanged: (v) => setModalState(() => tempCond = v ?? ''),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: tempSort,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Harga'),
                items: priceItems,
                onChanged: (v) => setModalState(() => tempSort = v ?? ''),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: tempMin,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Harga min (Rp)',
                      ),
                      onChanged: (v) => tempMin = v.trim(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      initialValue: tempMax,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Harga maks (Rp)',
                      ),
                      onChanged: (v) => tempMax = v.trim(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: tempDate,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Tanggal penambahan',
                ),
                items: dateItems,
                onChanged: (v) => setModalState(() => tempDate = v ?? ''),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _category = '';
                          _condition = '';
                          _sort = '';
                          _date = '';
                          _minPrice = '';
                          _maxPrice = '';
                        });
                        Navigator.pop(context);
                        _loadPage(1);
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        var low = tempMin;
                        var high = tempMax;
                        final lowValue = int.tryParse(low);
                        final highValue = int.tryParse(high);
                        if (lowValue != null &&
                            highValue != null &&
                            lowValue > highValue) {
                          final swap = low;
                          low = high;
                          high = swap;
                        }
                        setState(() {
                          _category = tempCat;
                          _condition = tempCond;
                          _sort = tempSort;
                          _date = tempDate;
                          _minPrice = low;
                          _maxPrice = high;
                        });
                        Navigator.pop(context);
                        _loadPage(1);
                      },
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pageButton(Widget child, {bool active = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? forest : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: active ? forest : Colors.grey.shade300),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            color: onTap == null && !active ? Colors.grey.shade400 : forest,
          ),
          child: child,
        ),
      ),
    );
  }

  void _submitSearch() {
    _query = _search.text.trim();
    _loadPage(1);
  }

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
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.of(context).viewPadding.bottom,
      ),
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
          if (product.isOwnedBy(widget.api.username))
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onOpenShop();
              },
              child: const Text('Kelola di Toko Saya'),
            )
          else
            AddToCartButton(api: widget.api, product: product),
        ],
      ),
    ),
  ).whenComplete(_loadFavorites);

  @override
  Widget build(BuildContext context) {
    final activeFilters =
        (_category.isNotEmpty ? 1 : 0) +
        (_condition.isNotEmpty ? 1 : 0) +
        (_sort.isNotEmpty ? 1 : 0) +
        (_date.isNotEmpty ? 1 : 0) +
        (_minPrice.isNotEmpty || _maxPrice.isNotEmpty ? 1 : 0);

    Widget? clearSearchButton;
    if (_query.isNotEmpty) {
      clearSearchButton = IconButton(
        icon: const Icon(Icons.close, size: 18),
        onPressed: () {
          _search.clear();
          _query = '';
          _loadPage(1);
        },
      );
    }

    Widget contentSection;
    if (_loading) {
      contentSection = const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (_error != null) {
      contentSection = MessagePanel(
        _error!,
        icon: Icons.wifi_off_rounded,
        action: FilledButton(
          onPressed: () => _loadPage(_page),
          child: const Text('Coba lagi'),
        ),
      );
    } else if (_items.isEmpty) {
      contentSection = const MessagePanel(
        'Belum ada barang yang cocok. Coba kata pencarian lain.',
      );
    } else {
      contentSection = Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = 12.0;
                final width = (constraints.maxWidth - gap) / 2;
                final textScale =
                    MediaQuery.textScalerOf(context).scale(14) / 14;
                // Beri ruang untuk teks produk ketika kartu menyempit.
                final minimumHeight =
                    _CatalogCard.imageHeight + 40 + 126 * textScale;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: gap,
                    mainAxisSpacing: gap,
                    mainAxisExtent: math.max(width / 0.62, minimumHeight),
                  ),
                  itemCount: _items.length,
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    return _CatalogCard(
                      product: item,
                      index: index,
                      isFavorite: _favoriteIds.contains(item.id),
                      isFavoriteBusy: _togglingFavorites.contains(item.id),
                      onToggleFavorite: () => _toggleFavorite(item),
                      onTap: () => _showProduct(item),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _pageButton(
                  const Icon(Icons.chevron_left, size: 18),
                  onTap: _page > 1 ? () => _loadPage(_page - 1) : null,
                ),
                const SizedBox(width: 8),
                _pageButton(
                  Text(
                    '$_page',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  active: true,
                  onTap: () => _loadPage(_page),
                ),
                if (_hasNext) ...[
                  const SizedBox(width: 8),
                  _pageButton(
                    Text(
                      '${_page + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () => _loadPage(_page + 1),
                  ),
                ],
                const SizedBox(width: 8),
                _pageButton(
                  const Icon(Icons.chevron_right, size: 18),
                  onTap: _hasNext ? () => _loadPage(_page + 1) : null,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFACC15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'KATALOG',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: Color(0xFF14361D),
                      ),
                    ),
                  ),
                  if (widget.api.isLoggedIn)
                    Tooltip(
                      message: 'Buka Toko Saya',
                      child: FilledButton.icon(
                        onPressed: widget.onOpenShop,
                        style: FilledButton.styleFrom(
                          backgroundColor: forest,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        icon: const Icon(Icons.storefront_outlined, size: 18),
                        label: const Text('Toko'),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Semua barang preloved',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF144522),
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Temukan barang bekas berkualitas dari sesama mahasiswa UI.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF615C51),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) {
              _query = value.trim();
              _loadPage(1);
            },
            decoration: InputDecoration(
              hintText: 'Cari nama barang...',
              hintStyle: TextStyle(color: Colors.grey.shade500),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
              prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ?clearSearchButton,
                  IconButton(
                    tooltip: 'Cari produk',
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    onPressed: _submitSearch,
                  ),
                ],
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(color: forest, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: OutlinedButton.icon(
            onPressed: _openFilterSheet,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF144522),
              padding: const EdgeInsets.symmetric(vertical: 13),
              side: BorderSide(
                color: activeFilters > 0 ? forest : Colors.grey.shade300,
                width: activeFilters > 0 ? 1.5 : 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            icon: const Icon(Icons.tune, size: 18),
            label: Text(
              activeFilters > 0 ? 'Filter ($activeFilters)' : 'Filter',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Text(
            _loading
                ? 'Memuat barang...'
                : 'Menampilkan ${_items.length} barang',
            style: const TextStyle(fontSize: 13, color: Color(0xFF615C51)),
          ),
        ),
        contentSection,
      ],
    );
  }
}

class _CatalogCard extends StatelessWidget {
  const _CatalogCard({
    required this.product,
    required this.index,
    required this.isFavorite,
    required this.isFavoriteBusy,
    required this.onToggleFavorite,
    required this.onTap,
  });

  final Product product;
  final int index;
  final bool isFavorite;
  final bool isFavoriteBusy;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;

  static const imageHeight = 135.0;

  static const _pastelColors = [
    Color(0xFFE3EFC1),
    Color(0xFFFDF0C2),
    Color(0xFFFBD8C5),
    Color(0xFFDCEEE7),
  ];

  @override
  Widget build(BuildContext context) {
    final bgColor = _pastelColors[index % _pastelColors.length];
    final isSoldOut = product.stock == 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: imageHeight,
                  width: double.infinity,
                  color: bgColor,
                  child: product.imageUrl.isEmpty
                      ? const Center(
                          child: Icon(
                            Icons.inventory_2_outlined,
                            size: 40,
                            color: forest,
                          ),
                        )
                      : Image.network(
                          product.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(
                              Icons.inventory_2_outlined,
                              size: 40,
                              color: forest,
                            ),
                          ),
                        ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 1.5,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: isFavoriteBusy ? null : onToggleFavorite,
                      child: SizedBox(
                        width: 30,
                        height: 30,
                        child: isFavoriteBusy
                            ? const Padding(
                                padding: EdgeInsets.all(7),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: forest,
                                ),
                              )
                            : Icon(
                                isFavorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                size: 16,
                                color: isFavorite
                                    ? const Color(0xFFEA580C)
                                    : forest,
                              ),
                      ),
                    ),
                  ),
                ),
                if (product.imageUrl.isEmpty)
                  const Positioned(
                    bottom: 6,
                    right: 10,
                    child: Text(
                      'FOTO',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Color(0xFF5A6B47),
                      ),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isSoldOut
                            ? Colors.grey.shade200
                            : const Color(0xFFE6F4EA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isSoldOut ? 'Sudah terjual' : product.condition,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSoldOut ? Colors.grey.shade700 : forest,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: Color(0xFF1F2937),
                        height: 1.25,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      rupiah(product.price),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF14532D),
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.seller,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
