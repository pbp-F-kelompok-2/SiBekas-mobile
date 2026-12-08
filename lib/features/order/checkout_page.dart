import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({required this.api, required this.items, super.key});
  final ApiClient api;
  final List<CartItemData> items;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pickupPoint = TextEditingController();
  final _courierAddress = TextEditingController();
  final _postalCode = TextEditingController();
  final _notes = TextEditingController();
  OrderDelivery _delivery = OrderDelivery.pickup;
  CheckoutPreview? _preview;
  ShippingQuote? _quote;
  int _previewRequest = 0;
  bool _loadingPreview = false;
  bool _submitting = false;
  String? _previewError;
  String? _submitError;

  bool get _isCourier => _delivery == OrderDelivery.courier;
  List<int> get _itemIds => widget.items.map((item) => item.id).toList();

  @override
  void initState() {
    super.initState();
    _fillFromProfile();
    _loadPreview();
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _pickupPoint,
      _courierAddress,
      _postalCode,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _fillFromProfile() async {
    try {
      final profile = await widget.api.profile();
      if (!mounted || _submitting) return;
      if (_name.text.isEmpty) _name.text = profile.fullName;
      if (_phone.text.isEmpty) _phone.text = profile.phone;
      if (_pickupPoint.text.isEmpty) _pickupPoint.text = profile.address;
      if (_courierAddress.text.isEmpty) _courierAddress.text = profile.address;
    } on ApiException {
      // Checkout still accepts manually entered contact details.
    }
  }

  void _clearPreview() {
    _previewRequest++;
    _preview = null;
    _quote = null;
    _previewError = null;
    _submitError = null;
    _loadingPreview = false;
  }

  Future<void> _loadPreview() async {
    final postalCode = _postalCode.text.trim();
    setState(_clearPreview);
    if (_isCourier && postalCode.length != 5) {
      setState(
        () => _previewError = 'Masukkan kode pos tujuan dengan 5 digit.',
      );
      return;
    }
    final request = _previewRequest;
    setState(() => _loadingPreview = true);
    try {
      final preview = await widget.api.previewCheckout(
        itemIds: _itemIds,
        delivery: _delivery,
        postalCode: _isCourier ? postalCode : null,
      );
      if (!mounted || request != _previewRequest) return;
      setState(() => _preview = preview);
    } on ApiException catch (error) {
      if (mounted && request == _previewRequest) {
        setState(() => _previewError = error.message);
      }
    } finally {
      if (mounted && request == _previewRequest) {
        setState(() => _loadingPreview = false);
      }
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi.' : null;

  String? _validatePhone(String? value) {
    final phone = (value ?? '').replaceAll(RegExp(r'[\s()-]'), '');
    return RegExp(r'^\+?[0-9]{9,15}$').hasMatch(phone)
        ? null
        : 'Gunakan 9 sampai 15 digit, misalnya 081234567890.';
  }

  Future<void> _submit() async {
    final preview = _preview;
    if (_submitting || preview == null || (_isCourier && _quote == null)) {
      return;
    }
    if (!_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final order = await widget.api.checkout(
        itemIds: _itemIds,
        recipientName: _name.text.trim(),
        phoneNumber: _phone.text.trim(),
        address: (_isCourier ? _courierAddress : _pickupPoint).text.trim(),
        notes: _notes.text.trim(),
        delivery: _delivery,
        checkoutToken: preview.token,
        quoteToken: _quote?.token,
      );
      if (mounted) Navigator.pop(context, order.number);
    } on ApiException catch (error) {
      if (mounted) setState(() => _submitError = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quote = _quote;
    final subtotal =
        _preview?.subtotal ??
        widget.items.fold<int>(0, (total, item) => total + item.total);
    final items =
        _preview?.items ??
        widget.items.map(
          (item) => CheckoutItem(
            item.product?.name ?? 'Produk',
            item.quantity,
            item.total,
          ),
        );
    final shipping = _isCourier ? quote?.cost : 0;
    final errorStyle = TextStyle(color: Theme.of(context).colorScheme.error);

    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: widget.api,
            builder: (context, _) => !widget.api.isLoggedIn
                ? const Center(
                    child: Text('Masuk kembali untuk melanjutkan checkout.'),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Barang yang dibeli',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          for (final item in items)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(item.name),
                              subtitle: Text('${item.quantity} barang'),
                              trailing: Text(rupiah(item.total)),
                            ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<OrderDelivery>(
                            initialValue: _delivery,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Metode penerimaan',
                            ),
                            items: [
                              for (final method in OrderDelivery.values)
                                DropdownMenuItem(
                                  value: method,
                                  child: Text(
                                    method.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: _submitting
                                ? null
                                : (method) {
                                    if (method == null || method == _delivery) {
                                      return;
                                    }
                                    setState(() {
                                      _delivery = method;
                                      _clearPreview();
                                    });
                                    if (!_isCourier) _loadPreview();
                                  },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _name,
                            enabled: !_submitting,
                            maxLength: 150,
                            decoration: const InputDecoration(
                              labelText: 'Nama penerima',
                            ),
                            validator: _required,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _phone,
                            enabled: !_submitting,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Nomor telepon',
                              hintText: '081234567890',
                            ),
                            validator: _validatePhone,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: ValueKey(_delivery),
                            controller: _isCourier
                                ? _courierAddress
                                : _pickupPoint,
                            enabled: !_submitting,
                            maxLines: 2,
                            maxLength: 1000,
                            decoration: InputDecoration(
                              labelText: _isCourier
                                  ? 'Alamat pengiriman'
                                  : 'Titik temu di kampus',
                              hintText: _isCourier
                                  ? 'Jalan, nomor rumah, dan wilayah'
                                  : 'Kantin Fasilkom UI',
                            ),
                            validator: _required,
                          ),
                          if (_isCourier) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _postalCode,
                              enabled: !_submitting,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              maxLength: 5,
                              decoration: const InputDecoration(
                                labelText: 'Kode pos tujuan',
                              ),
                              onChanged: (_) => setState(_clearPreview),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _notes,
                            enabled: !_submitting,
                            maxLines: 2,
                            maxLength: 500,
                            decoration: const InputDecoration(
                              labelText: 'Catatan untuk penjual (opsional)',
                            ),
                          ),
                          if (_loadingPreview)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: LinearProgressIndicator(),
                            ),
                          if (_previewError != null)
                            Text(_previewError!, style: errorStyle),
                          if (_isCourier ||
                              _previewError != null ||
                              _submitError != null)
                            OutlinedButton.icon(
                              onPressed: _submitting || _loadingPreview
                                  ? null
                                  : _loadPreview,
                              icon: const Icon(Icons.refresh),
                              label: Text(
                                _isCourier ? 'Hitung ongkir' : 'Perbarui total',
                              ),
                            ),
                          if (_isCourier && _preview != null)
                            DropdownButtonFormField<ShippingQuote>(
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Layanan kurir',
                              ),
                              items: [
                                for (final rate in _preview!.quotes)
                                  DropdownMenuItem(
                                    value: rate,
                                    child: Text(
                                      '${rate.courier} ${rate.service} · ${rupiah(rate.cost)}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: _submitting
                                  ? null
                                  : (rate) => setState(() {
                                      _quote = rate;
                                      _submitError = null;
                                    }),
                            ),
                          if (quote != null && quote.eta.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text('Estimasi pengiriman ${quote.eta}'),
                            ),
                          const SizedBox(height: 12),
                          Card(
                            child: Column(
                              children: [
                                ListTile(
                                  title: const Text('Subtotal'),
                                  trailing: Text(rupiah(subtotal)),
                                ),
                                ListTile(
                                  title: const Text('Ongkos kirim'),
                                  trailing: Text(
                                    shipping == null ? '—' : rupiah(shipping),
                                  ),
                                ),
                                const Divider(height: 1),
                                ListTile(
                                  title: const Text('Total bayar'),
                                  subtitle: const Text(
                                    'Bayar saat diterima (COD)',
                                  ),
                                  trailing: Text(
                                    shipping == null
                                        ? '—'
                                        : rupiah(subtotal + shipping),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_submitError != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(_submitError!, style: errorStyle),
                            ),
                          FilledButton(
                            onPressed:
                                _preview == null ||
                                    shipping == null ||
                                    _submitting
                                ? null
                                : _submit,
                            child: Text(
                              _submitting ? 'Memproses...' : 'Buat pesanan',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
