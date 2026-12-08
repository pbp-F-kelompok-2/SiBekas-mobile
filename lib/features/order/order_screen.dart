import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import 'order_detail_screen.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({required this.api, super.key});
  final ApiClient api;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  static const _statuses = {
    '': 'Semua status',
    'active': 'Sedang berjalan',
    'pending': 'Menunggu pembayaran',
    'processing': 'Diproses',
    'shipped': 'Dikirim / siap diambil',
    'completed': 'Selesai',
    'cancelled': 'Dibatalkan',
  };

  OrderRole _role = OrderRole.buyer;
  String _status = '';
  int _revision = 0;

  void _openDetail(OrderData order) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailScreen(
          api: widget.api,
          id: order.id,
          role: _role,
          onChanged: () {
            if (mounted) setState(() => _revision++);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = _role;
    final status = _status;
    final title = switch (role) {
      OrderRole.buyer => 'Riwayat pembelian',
      OrderRole.seller => 'Dashboard penjualan',
      OrderRole.staff => 'Antrean serah terima kampus',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ModuleHeader(
          'Pesanan saya.',
          'Pantau pembelian dan kelola pesanan dari pembeli.',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final option in OrderRole.values)
                    if (option != OrderRole.staff || widget.api.isStaff)
                      ChoiceChip(
                        label: Text(option.label),
                        selected: option == role,
                        onSelected: (selected) {
                          if (!selected) return;
                          setState(() {
                            _role = option;
                            _status = option == OrderRole.staff ? 'active' : '';
                          });
                        },
                      ),
                ],
              ),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (role == OrderRole.seller) ...[
                RemoteContent<SellerDashboardData>(
                  key: ValueKey(_revision),
                  load: widget.api.sellerDashboard,
                  builder: (summary) => _SellerSummary(summary),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey(role),
                initialValue: status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status pesanan'),
                items: [
                  for (final entry in _statuses.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: (value) => setState(() => _status = value ?? ''),
              ),
              PagedList<OrderData>(
                key: ValueKey((role, status, _revision)),
                load: (page) =>
                    widget.api.orders(role, pageNumber: page, status: status),
                emptyMessage: 'Belum ada pesanan untuk status ini.',
                itemBuilder: (order) => Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openDetail(order),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  order.number,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          Text(
                            MaterialLocalizations.of(
                              context,
                            ).formatMediumDate(order.createdAt.toLocal()),
                          ),
                          const SizedBox(height: 8),
                          Chip(label: Text(order.status)),
                          const SizedBox(height: 8),
                          for (final item in order.items)
                            Text('${item.name} × ${item.quantity}'),
                          const Divider(height: 24),
                          Text(order.delivery),
                          const SizedBox(height: 4),
                          Text(
                            rupiah(
                              role == OrderRole.seller
                                  ? order.sellerSubtotal ?? order.subtotal
                                  : order.total,
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SellerSummary extends StatelessWidget {
  const _SellerSummary(this.summary);
  final SellerDashboardData summary;

  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      children: [
        ListTile(
          leading: const Icon(Icons.storefront_outlined),
          title: const Text('Listing aktif'),
          trailing: Text('${summary.activeListings}'),
        ),
        ListTile(
          leading: const Icon(Icons.pending_actions_outlined),
          title: const Text('Pesanan berjalan'),
          trailing: Text('${summary.activeOrders}'),
        ),
        ListTile(
          leading: const Icon(Icons.check_circle_outline),
          title: const Text('Pesanan selesai'),
          trailing: Text('${summary.completedOrders}'),
        ),
        const Divider(height: 1),
        ListTile(
          leading: const Icon(Icons.payments_outlined),
          title: const Text('Pendapatan dari barang terjual'),
          trailing: Text(
            rupiah(summary.revenue),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}
