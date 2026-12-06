import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';

/// Form checkout untuk barang keranjang yang dicentang.
/// Pesanan dibuat oleh modul Order di Django (ambil di kampus, bayar COD).
/// Kalau berhasil, halaman ini mengembalikan nomor pesanan lewat Navigator.pop.
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({required this.api, required this.items, super.key});
  final ApiClient api;
  final List<CartItemData> items;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fillFromProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Mengisi form dengan data profil supaya pengguna tidak mengetik ulang.
  Future<void> _fillFromProfile() async {
    try {
      final profile = await widget.api.profile();
      if (!mounted) return;
      setState(() {
        _nameController.text = profile.fullName;
        _phoneController.text = profile.phone;
        _addressController.text = profile.address;
      });
    } on ApiException {
      // Profil gagal dimuat: form tetap bisa diisi manual.
    }
  }

  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Bagian ini wajib diisi.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor telepon wajib diisi.';
    }
    if (int.tryParse(value.trim()) == null) {
      return 'Nomor telepon hanya boleh berisi angka.';
    }
    if (value.trim().length < 9 || value.trim().length > 15) {
      return 'Gunakan 9 sampai 15 digit, misalnya 081234567890.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final List<int> itemIds = [];
    for (final item in widget.items) {
      itemIds.add(item.id);
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final order = await widget.api.checkout(
        itemIds: itemIds,
        recipientName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        notes: _notesController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, order.number);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    int total = 0;
    for (final item in widget.items) {
      total += item.total;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Barang yang dibeli',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final item in widget.items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.product?.name ?? 'Produk'),
                    subtitle: Text('${item.quantity} barang'),
                    trailing: Text(rupiah(item.total)),
                  ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Total bayar'),
                  subtitle: const Text('Ambil di kampus UI, bayar di tempat'),
                  trailing: Text(
                    rupiah(total),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(labelText: 'Nama penerima'),
                  validator: _validateRequired,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  enabled: !_isSubmitting,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor telepon',
                    hintText: '081234567890',
                  ),
                  validator: _validatePhone,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _addressController,
                  enabled: !_isSubmitting,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Titik temu di kampus',
                    hintText: 'Contoh: Kantin Fasilkom UI',
                  ),
                  validator: _validateRequired,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  enabled: !_isSubmitting,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan untuk penjual (opsional)',
                  ),
                ),
                const SizedBox(height: 20),
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: Text(_isSubmitting ? 'Memproses...' : 'Buat pesanan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
