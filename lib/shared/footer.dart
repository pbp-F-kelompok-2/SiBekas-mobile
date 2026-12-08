import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Footer hijau di bagian paling bawah setiap tab.
/// Setiap link memanggil fungsi yang dikirim dari AppShell.
class SiBekasFooter extends StatelessWidget {
  const SiBekasFooter({
    required this.onOpenCatalog,
    required this.onOpenCart,
    required this.onOpenProfile,
    required this.onOpenOrders,
    required this.onOpenReviews,
    required this.onSell,
    super.key,
  });

  final VoidCallback onOpenCatalog;
  final VoidCallback onOpenCart;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenReviews;
  final VoidCallback onSell;

  /// Judul kelompok link, misalnya "JELAJAH".
  Widget _buildGroupTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 6),
      child: Text(
        title,
        style: const TextStyle(
          color: kiwi,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  /// Satu link di footer.
  Widget _buildLink(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: forest,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: lime,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.eco_outlined, size: 18, color: forest),
              ),
              const SizedBox(width: 10),
              const Text(
                'SiBekas',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Marketplace barang preloved khusus mahasiswa Universitas '
            'Indonesia. Pakai ulang, hemat lebih banyak, belanja lebih sadar.',
            style: TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: lime,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.eco_outlined, size: 14, color: forest),
                SizedBox(width: 6),
                Text(
                  'Conscious shopping',
                  style: TextStyle(
                    color: forest,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          _buildGroupTitle('JELAJAH'),
          _buildLink('Katalog', onOpenCatalog),
          _buildLink('Keranjang', onOpenCart),
          _buildGroupTitle('AKUN'),
          _buildLink('Profil Saya', onOpenProfile),
          _buildLink('Pesanan', onOpenOrders),
          _buildLink('Ulasan', onOpenReviews),
          _buildGroupTitle('PENJUAL'),
          _buildLink('Jual Barang', onSell),
          _buildLink('Pasang Listing', onSell),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFF3F7350), height: 1),
          const SizedBox(height: 16),
          const Text(
            '© 2026 SiBekas. Dibuat oleh mahasiswa UI. Bukan situs resmi '
            'Universitas Indonesia.',
            style: TextStyle(color: Colors.white, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ongkir oleh RajaOngkir · Data awal produk oleh DummyJSON',
            style: TextStyle(color: Colors.white, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }
}
