import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({
    required this.api,
    required this.id,
    required this.role,
    required this.onChanged,
    super.key,
  });

  final ApiClient api;
  final String id;
  final OrderRole role;
  final VoidCallback onChanged;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<OrderDetailData> _order;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _order = widget.api.orderDetail(widget.id, widget.role);
  }

  void _reload() {
    final order = widget.api.orderDetail(widget.id, widget.role);
    setState(() {
      _order = order;
    });
  }

  Future<void> _apply(OrderDetailData order, OrderAction action) async {
    final label = _actionLabel(order, action);
    final trackingNumber = await showDialog<String>(
      context: context,
      builder: (context) => _OrderActionDialog(
        label: label,
        action: action,
        needsTracking: action == OrderAction.ship && order.isCourier,
      ),
    );
    if (!mounted || trackingNumber == null || _updating) return;
    setState(() => _updating = true);
    try {
      final updated = await widget.api.updateOrder(
        order.id,
        widget.role,
        action,
        trackingNumber: trackingNumber,
      );
      if (!mounted) return;
      setState(() {
        _order = Future.value(updated);
      });
      widget.onChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status pesanan diperbarui.')),
      );
    } on ApiException catch (error) {
      if (!mounted || !widget.api.isLoggedIn) return;
      if (error.statusCode == 400) _reload();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  String _actionLabel(OrderDetailData order, OrderAction action) =>
      action == OrderAction.ship && !order.isCourier
      ? 'Tandai siap diambil'
      : action.label;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_updating,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Detail pesanan'),
        actions: [
          IconButton(
            tooltip: 'Perbarui',
            onPressed: _updating ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.api,
          builder: (context, _) => !widget.api.isLoggedIn
              ? const Center(
                  child: Text('Masuk kembali untuk membuka pesanan.'),
                )
              : FutureBuilder<OrderDetailData>(
                  future: _order,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: MessagePanel(
                          snapshot.error.toString(),
                          action: FilledButton(
                            onPressed: _reload,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      );
                    }
                    return _buildDetail(context, snapshot.requireData);
                  },
                ),
        ),
      ),
    ),
  );

  Widget _buildDetail(BuildContext context, OrderDetailData order) {
    final dates = MaterialLocalizations.of(context);
    final seller = widget.role == OrderRole.seller;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(order.number, style: Theme.of(context).textTheme.headlineSmall),
        Text(dates.formatMediumDate(order.createdAt.toLocal())),
        Align(
          alignment: Alignment.centerLeft,
          child: Chip(label: Text(order.status)),
        ),
        _DetailSection(
          title: 'Penerima dan pengiriman',
          children: [
            Text(order.delivery),
            if (order.recipient.isNotEmpty) Text(order.recipient),
            if (order.phone.isNotEmpty) SelectableText(order.phone),
            if (order.address.isNotEmpty) SelectableText(order.address),
            if (order.isCourier && order.destination.isNotEmpty)
              Text('Kode pos ${order.destination}'),
            if (order.notes.isNotEmpty) Text('Catatan · ${order.notes}'),
            if (order.isCourier && order.shippingService.isNotEmpty)
              Text(order.shippingService),
            if (order.isCourier && order.shippingEta.isNotEmpty)
              Text('Estimasi ${order.shippingEta}'),
            if (order.isCourier)
              SelectableText(
                'Resi · ${order.trackingNumber.isEmpty ? 'Belum tersedia' : order.trackingNumber}',
              ),
          ],
        ),
        _DetailSection(
          title: 'Barang pesanan',
          children: [
            for (final item in order.items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ProductImage(item.thumbnail, size: 44),
                title: Text(item.name),
                subtitle: Text(
                  '${item.seller}\n${item.quantity} × ${rupiah(item.unitPrice)}',
                ),
                trailing: Text(rupiah(item.total)),
              ),
          ],
        ),
        _DetailSection(
          title: 'Pembayaran',
          children: [
            if (order.paymentMethod.isNotEmpty) Text(order.paymentMethod),
            Text(order.paymentStatus),
            const Divider(),
            if (seller)
              _AmountRow(
                'Subtotal barangmu',
                order.sellerSubtotal ?? order.subtotal,
              )
            else ...[
              _AmountRow('Subtotal barang', order.subtotal),
              _AmountRow('Ongkos kirim', order.shippingCost),
              _AmountRow('Total pesanan', order.total),
            ],
          ],
        ),
        if (order.events.isNotEmpty)
          _DetailSection(
            title: 'Riwayat status',
            children: [
              for (final event in order.events)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history),
                  title: Text(event.status),
                  subtitle: Text(
                    '${dates.formatMediumDate(event.createdAt.toLocal())} · '
                    '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(event.createdAt.toLocal()))}\n'
                    '${event.description}',
                  ),
                ),
            ],
          ),
        if (_updating) const LinearProgressIndicator(),
        for (final action in order.actions)
          if (action == OrderAction.cancel)
            OutlinedButton(
              onPressed: _updating ? null : () => _apply(order, action),
              child: Text(_actionLabel(order, action)),
            )
          else
            FilledButton(
              onPressed: _updating ? null : () => _apply(order, action),
              child: Text(_actionLabel(order, action)),
            ),
      ],
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 6,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...children,
        ],
      ),
    ),
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.amount);
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      Text(rupiah(amount), style: const TextStyle(fontWeight: FontWeight.bold)),
    ],
  );
}

class _OrderActionDialog extends StatefulWidget {
  const _OrderActionDialog({
    required this.label,
    required this.action,
    required this.needsTracking,
  });
  final String label;
  final OrderAction action;
  final bool needsTracking;

  @override
  State<_OrderActionDialog> createState() => _OrderActionDialogState();
}

class _OrderActionDialogState extends State<_OrderActionDialog> {
  final _form = GlobalKey<FormState>();
  final _tracking = TextEditingController();

  @override
  void dispose() {
    _tracking.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.label),
    scrollable: true,
    content: widget.needsTracking
        ? Form(
            key: _form,
            child: TextFormField(
              controller: _tracking,
              autofocus: true,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Nomor resi'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Masukkan nomor resi pengiriman.'
                  : null,
            ),
          )
        : Text(switch (widget.action) {
            OrderAction.cancel =>
              'Batalkan pesanan ini dan kembalikan stok ke penjual?',
            OrderAction.complete =>
              'Sudah menerima seluruh barang dari pesanan ini?',
            OrderAction.ship =>
              'Barang sudah siap diserahkan di titik temu kampus?',
            OrderAction.pay => 'Jalankan simulasi pembayaran pesanan ini?',
          }),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Kembali'),
      ),
      FilledButton(
        onPressed: () {
          if (widget.needsTracking && !_form.currentState!.validate()) return;
          Navigator.pop(context, _tracking.text.trim());
        },
        child: const Text('Konfirmasi'),
      ),
    ],
  );
}
