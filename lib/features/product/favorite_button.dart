import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';

class FavoriteButton extends StatefulWidget {
  const FavoriteButton({required this.api, required this.product, super.key});
  final ApiClient api;
  final Product product;
  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  bool _favorite = false;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      var page = 1;
      while (true) {
        final result = await widget.api.page<Product>(
          'profile/favorites/',
          Product.fromJson,
          page: page,
        );
        if (result.items.any((item) => item.id == widget.product.id)) {
          if (mounted) setState(() => _favorite = true);
          break;
        }
        if (!result.hasNext) break;
        page++;
      }
    } catch (_) {}
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _toggle() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      if (_favorite) {
        await widget.api.removeFavorite(widget.product.id);
      } else {
        await widget.api.addFavorite(widget.product.id);
      }
      if (mounted) setState(() => _favorite = !_favorite);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: _busy ? null : _toggle,
    icon: Icon(
      _favorite ? Icons.favorite : Icons.favorite_border,
      color: forest,
    ),
    label: Text(_favorite ? 'Hapus dari favorit' : 'Tambah ke favorit'),
  );
}
