import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import 'auth_widgets.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.api,
    this.onBack,
    this.onRegister,
    super.key,
  });
  final ApiClient api;

  /// Dipakai oleh AuthFlow. Kalau null, layar ini dibuka lewat Navigator.
  final VoidCallback? onBack, onRegister;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController(),
      _password = TextEditingController();
  bool _busy = false, _obscure = true;
  String? _error;

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.login(_username.text, _password.text);
      if (mounted && Navigator.of(context).canPop()) Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openRegister() {
    if (widget.onRegister != null) {
      widget.onRegister!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RegisterScreen(api: widget.api)),
      );
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthBackground(
    child: AuthBody(
      onBack:
          widget.onBack ??
          (Navigator.of(context).canPop()
              ? () => Navigator.pop(context)
              : null),
      children: [
        const SizedBox(height: 24),
        const Center(child: AuthLogo()),
        const SizedBox(height: 20),
        const AuthTitle('Selamat datang kembali!'),
        const SizedBox(height: 8),
        const Text(
          'Gunakan username dan kata sandi yang sama dengan website SiBekas.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF615C51), height: 1.4),
        ),
        const SizedBox(height: 28),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _username,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Isi username.' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Kata sandi',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _obscure
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Isi kata sandi.' : null,
                ),
                const SizedBox(height: 20),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                AuthButton(
                  label: _busy ? 'Memproses...' : 'Masuk',
                  onPressed: _busy ? null : _submit,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _busy ? null : _openRegister,
                  child: const Text('Belum punya akun? Daftar'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
