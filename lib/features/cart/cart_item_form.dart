import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../shared/widgets.dart';

/// Form untuk mengetik jumlah barang secara langsung.
/// Halaman ini mengembalikan jumlah baru lewat Navigator.pop.
class CartItemFormPage extends StatefulWidget {
  const CartItemFormPage({required this.item, super.key});
  final CartItemData item;

  @override
  State<CartItemFormPage> createState() => _CartItemFormPageState();
}

class _CartItemFormPageState extends State<CartItemFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _quantityController;

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(
      text: widget.item.quantity.toString(),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  String? _validateQuantity(String? value) {
    final stock = widget.item.product?.stock ?? 0;
    if (value == null || value.trim().isEmpty) {
      return 'Jumlah tidak boleh kosong.';
    }
    final quantity = int.tryParse(value.trim());
    if (quantity == null) {
      return 'Jumlah harus berupa angka.';
    }
    if (quantity < 1) {
      return 'Jumlah minimal 1.';
    }
    if (quantity > stock) {
      return 'Jumlah melebihi stok. Stok tersisa $stock.';
    }
    return null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final quantity = int.parse(_quantityController.text.trim());
      Navigator.pop(context, quantity);
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.item.product;
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah jumlah')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ProductImage(product?.imageUrl ?? '', size: 72),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product?.name ?? 'Produk tidak tersedia',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (product != null)
                            Text(
                              '${rupiah(product.price)} per barang, stok ${product.stock}',
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah barang',
                    hintText: 'Contoh: 2',
                  ),
                  validator: _validateQuantity,
                  onFieldSubmitted: (value) => _submit(),
                ),
                const SizedBox(height: 20),
                FilledButton(onPressed: _submit, child: const Text('Simpan')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
