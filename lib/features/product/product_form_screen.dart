import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../models/models.dart';

const productConditions = {
  'new': 'Baru',
  'like_new': 'Seperti Baru',
  'good': 'Baik',
  'fair': 'Layak Pakai',
};

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({
    required this.api,
    required this.categories,
    this.product,
    super.key,
  });
  final ApiClient api;
  final List<ProductCategory> categories;
  final Product? product;
  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _data = <String, dynamic>{};
  bool _saving = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    setState(() => _saving = true);
    try {
      await widget.api.saveProduct(widget.product?.id, _data);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    String key,
    String label,
    String initial, {
    bool number = false,
    bool optional = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      initialValue: initial,
      keyboardType: number ? TextInputType.number : null,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty && !optional) return '$label wajib diisi.';
        if (number && int.tryParse(text) == null) return 'Harus angka.';
        return null;
      },
      onSaved: (value) =>
          _data[key] = number ? int.parse(value!.trim()) : value!.trim(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final hasCategory = widget.categories.any((c) => c.id == p?.categoryId);
    return Scaffold(
      appBar: AppBar(title: Text(p == null ? 'Jual barang' : 'Ubah produk')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _field('name', 'Nama produk', p?.name ?? ''),
            _field('description', 'Deskripsi', p?.description ?? ''),
            _field('price', 'Harga (Rp)', '${p?.price ?? ''}', number: true),
            _field('stock', 'Stok', '${p?.stock ?? 1}', number: true),
            if (widget.categories.isNotEmpty)
              DropdownButtonFormField<int?>(
                initialValue: hasCategory ? p?.categoryId : null,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Lainnya')),
                  for (final c in widget.categories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (_) {},
                onSaved: (value) => _data['category'] = value,
              ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: productConditions.containsKey(p?.conditionCode)
                  ? p!.conditionCode
                  : 'good',
              decoration: const InputDecoration(labelText: 'Kondisi'),
              items: [
                for (final entry in productConditions.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (_) {},
              onSaved: (value) => _data['condition'] = value,
            ),
            const SizedBox(height: 16),
            _field(
              'thumbnail',
              'URL foto (opsional)',
              p?.imageUrl ?? '',
              optional: true,
            ),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
