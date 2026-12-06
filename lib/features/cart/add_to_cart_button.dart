import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';
import '../auth/login_screen.dart';

/// Tombol "Tambah ke keranjang" yang dipasang di detail produk.
class AddToCartButton extends StatefulWidget {
  const AddToCartButton({required this.api, required this.product, super.key});
  final ApiClient api;
  final Product product;

  @override
  State<AddToCartButton> createState() => _AddToCartButtonState();
}

class _AddToCartButtonState extends State<AddToCartButton> {
  bool _isAdding = false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addToCart() async {
    // Keranjang adalah data pribadi, jadi pengguna harus masuk dulu.
    if (!widget.api.isLoggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => LoginScreen(api: widget.api)),
      );
      if (!mounted || !widget.api.isLoggedIn) return;
    }

    setState(() {
      _isAdding = true;
    });
    try {
      await widget.api.addToCart(widget.product.id, 1);
      if (!mounted) return;
      _showMessage('${widget.product.name} ditambahkan ke keranjang.');
      Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } finally {
      if (mounted) {
        setState(() {
          _isAdding = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSoldOut = widget.product.stock == 0;

    String label = 'Tambah ke keranjang';
    if (isSoldOut) {
      label = 'Stok habis';
    } else if (_isAdding) {
      label = 'Menambahkan...';
    }

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: isSoldOut || _isAdding ? null : _addToCart,
        icon: const Icon(Icons.add_shopping_cart),
        label: Text(label),
      ),
    );
  }
}
