import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';

const _fieldFill = Color(0xFFFBF6EC);
const _labelColor = Color(0xFF14361D);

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
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  OutlineInputBorder _border(Color color, [double width = 1.2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  InputDecoration _decoration({String? hint, String? helper}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade500),
        helperText: helper,
        helperStyle: const TextStyle(fontSize: 12, color: Color(0xFF615C51)),
        filled: true,
        fillColor: _fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: _border(forest.withValues(alpha: 0.7)),
        focusedBorder: _border(forest, 2),
        errorBorder: _border(Colors.red.shade700),
        focusedErrorBorder: _border(Colors.red.shade700, 2),
      );

  Widget _labeled(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _labelColor,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    ),
  );

  Widget _field(
    String key,
    String label,
    String initial, {
    bool number = false,
    bool optional = false,
    int? min,
    int lines = 1,
    String? hint,
    String? helper,
  }) => _labeled(
    label,
    TextFormField(
      key: ValueKey('field-$key'),
      initialValue: initial,
      enabled: !_saving,
      keyboardType: number ? TextInputType.number : null,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 2,
      decoration: _decoration(hint: hint, helper: helper),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty && !optional) return '$label wajib diisi.';
        if (number) {
          final amount = int.tryParse(text);
          if (amount == null) return 'Masukkan angka bulat.';
          if (amount < (min ?? 0)) {
            return min == null ? '$label minimal 0.' : 'Minimal $min.';
          }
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
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFACC15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'JUAL BARANG',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: _labelColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              p == null ? 'Tambah produk' : 'Ubah produk',
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: forest,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              p == null
                  ? 'Yuk, isi informasi barang yang ingin kamu jual di SiBekas.'
                  : 'Perbarui informasi barang yang kamu jual di SiBekas.',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF615C51),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: forest, width: 1.2),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field('name', 'Nama produk', p?.name ?? ''),
                    _field(
                      'description',
                      'Deskripsi produk',
                      p?.description ?? '',
                      lines: 4,
                    ),
                    if (widget.categories.isNotEmpty)
                      _labeled(
                        'Kategori',
                        DropdownButtonFormField<int?>(
                          initialValue: hasCategory ? p?.categoryId : null,
                          isExpanded: true,
                          decoration: _decoration(),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('---------'),
                            ),
                            for (final c in widget.categories)
                              DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name),
                              ),
                          ],
                          onChanged: _saving ? null : (_) {},
                          onSaved: (value) => _data['category'] = value,
                        ),
                      ),
                    _field(
                      'price',
                      'Harga (Rp)',
                      '${p?.price ?? ''}',
                      number: true,
                      min: 1,
                    ),
                    _field(
                      'stock',
                      'Stok',
                      '${p?.stock ?? 1}',
                      number: true,
                      min: p == null ? 1 : 0,
                    ),
                    _labeled(
                      'Kondisi barang',
                      DropdownButtonFormField<String>(
                        initialValue:
                            Product.conditions.containsKey(p?.conditionCode)
                            ? p!.conditionCode
                            : 'good',
                        isExpanded: true,
                        decoration: _decoration(),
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
                    ),
                    _field('brand', 'Merek', p?.brand ?? '', optional: true),
                    _field(
                      'weight_grams',
                      'Berat (gram)',
                      '${p?.weightGrams ?? 500}',
                      number: true,
                      min: 1,
                      helper: 'Dipakai untuk perhitungan ongkir (RajaOngkir).',
                    ),
                    _field(
                      'thumbnail',
                      'URL foto produk',
                      p?.imageUrl ?? '',
                      optional: true,
                      hint: 'https://contoh.com/foto.jpg',
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: forest,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        _saving
                            ? 'Menyimpan...'
                            : (p == null
                                  ? 'Tambahkan produk'
                                  : 'Simpan perubahan'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: forest,
                        side: const BorderSide(color: forest, width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
