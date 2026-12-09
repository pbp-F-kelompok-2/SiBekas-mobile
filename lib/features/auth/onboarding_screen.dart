import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'auth_widgets.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({required this.onStart, super.key});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => AuthBackground(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: AuthLogo(size: 96)),
              const SizedBox(height: 28),
              const Text(
                'SiBekas',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: forest,
                  fontFamily: 'Poppins',
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Barang lama, cerita baru',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: forest,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Marketplace barang preloved untuk civitas akademika '
                'Universitas Indonesia. Pakai ulang, hemat lebih banyak, '
                'belanja lebih sadar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF615C51), height: 1.5),
              ),
              const SizedBox(height: 40),
              AuthButton(label: 'Mulai', onPressed: onStart),
            ],
          ),
        ),
      ),
    ),
  );
}
