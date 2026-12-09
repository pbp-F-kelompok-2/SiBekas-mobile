import 'package:flutter/material.dart';
import '../../core/theme.dart';

/// Latar halaman autentikasi: dua lingkaran dekoratif di pojok kiri atas.
class AuthBackground extends StatelessWidget {
  const AuthBackground({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        Positioned(
          left: -80,
          top: -100,
          child: _circle(240, kiwi.withValues(alpha: 0.6)),
        ),
        Positioned(
          left: -30,
          top: -70,
          child: _circle(150, lime.withValues(alpha: 0.28)),
        ),
        SafeArea(child: child),
      ],
    ),
  );

  Widget _circle(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Logo SiBekas: kotak lime berisi daun.
class AuthLogo extends StatelessWidget {
  const AuthLogo({this.size = 72, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: lime,
      borderRadius: BorderRadius.circular(size * 0.26),
      border: Border.all(color: forest, width: 2.5),
      boxShadow: [
        BoxShadow(color: forest, offset: Offset(size * 0.05, size * 0.05)),
      ],
    ),
    child: Icon(Icons.eco_outlined, size: size * 0.55, color: forest),
  );
}

class AuthTitle extends StatelessWidget {
  const AuthTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: const TextStyle(
      color: forest,
      fontFamily: 'Poppins',
      fontSize: 30,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
    ),
  );
}

/// Kolom konten di tengah dengan lebar maksimal 440 dan bisa di-scroll.
class AuthBody extends StatelessWidget {
  const AuthBody({required this.children, this.onBack, super.key});
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: onBack == null
            ? const SizedBox(height: 48)
            : IconButton(
                tooltip: 'Kembali',
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back, color: forest),
              ),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// Tombol utama berbentuk membulat, tinggi 52.
class AuthButton extends StatelessWidget {
  const AuthButton({required this.label, required this.onPressed, super.key});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    child: Text(label),
  );
}
