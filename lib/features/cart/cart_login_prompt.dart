import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Halaman keranjang untuk pengunjung yang belum login.
/// Mengajak masuk ke akun lewat satu tombol.
class CartLoginPrompt extends StatelessWidget {
  const CartLoginPrompt({required this.onLogin, super.key});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: sun,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'KERANJANG',
              style: TextStyle(
                color: forest,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Keranjang belanja',
            style: TextStyle(
              color: forest,
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Masuk dulu supaya barang pilihanmu tersimpan di akunmu.',
            style: TextStyle(
              color: Color(0xFF615C51),
              fontSize: 16,
              height: 1.5,
            ),
          ),
          // Jarak supaya ikon, tulisan, dan tombol berada di tengah layar.
          const SizedBox(height: 96),
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: lime,
                shape: BoxShape.circle,
                border: Border.all(color: forest, width: 2),
                boxShadow: const [
                  BoxShadow(color: forest, offset: Offset(3, 3)),
                ],
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 40,
                color: forest,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text(
              'Keranjangmu menunggu',
              style: TextStyle(
                color: forest,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onLogin,
              child: const Text('Masuk ke akun'),
            ),
          ),
        ],
      ),
    );
  }
}
