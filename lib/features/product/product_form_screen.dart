import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../models/models.dart';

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
    if (_saving || !_formKey.currentState!.validate()) return;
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
      enabled: !_saving,
      keyboardType: number ? TextInputType.number : null,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty && !optional) return '$label wajib diisi.';
        if (number) {
          final amount = int.tryParse(text);
          if (amount == null) return 'Masukkan angka bulat.';
          if (amount < 0) return '$label minimal 0.';
        }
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
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(p == null ? 'Jual barang' : 'Ubah produk')),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field('name', 'Nama produk', p?.name ?? ''),
                _field('description', 'Deskripsi', p?.description ?? ''),
                _field(
                  'price',
                  'Harga (Rp)',
                  '${p?.price ?? ''}',
                  number: true,
                ),
                _field('stock', 'Stok', '${p?.stock ?? 1}', number: true),
                if (widget.categories.isNotEmpty)
                  DropdownButtonFormField<int?>(
                    initialValue: hasCategory ? p?.categoryId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Lainnya'),
                      ),
                      for (final c in widget.categories)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: _saving ? null : (_) {},
                    onSaved: (value) => _data['category'] = value,
                  ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: Product.conditions.containsKey(p?.conditionCode)
                      ? p!.conditionCode
                      : 'good',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kondisi'),
                  items: [
                    for (final entry in Product.conditions.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: _saving ? null : (_) {},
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
        ),
      ),
    );
  }
}
