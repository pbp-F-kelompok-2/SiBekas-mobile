import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import 'auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    required this.api,
    this.onBack,
    this.onLogin,
    super.key,
  });
  final ApiClient api;

  /// Dipakai oleh AuthFlow. Kalau null, layar ini dibuka lewat Navigator.
  final VoidCallback? onBack, onLogin;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController();
  bool _busy = false, _obscure = true;
  String? _error;

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.register(
        username: _username.text,
        email: _email.text,
        password: _password.text,
        confirmPassword: _confirm.text,
      );
      // Sudah otomatis login. Di AuthFlow, AuthGate yang berpindah ke aplikasi.
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openLogin() {
    if (widget.onLogin != null) {
      widget.onLogin!();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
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
        const SizedBox(height: 8),
        const Center(child: AuthLogo(size: 60)),
        const SizedBox(height: 16),
        const AuthTitle('Buat akun SiBekas'),
        const SizedBox(height: 8),
        const Text(
          'Gunakan email UI (@ui.ac.id). Akun ini juga bisa dipakai di website.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF615C51), height: 1.4),
        ),
        const SizedBox(height: 24),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _username,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.newUsername],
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
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email UI',
                    hintText: 'nama@ui.ac.id',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                  validator: (v) {
                    final email = v?.trim().toLowerCase() ?? '';
                    if (email.isEmpty) return 'Isi email.';
                    if (!email.endsWith('@ui.ac.id')) {
                      return 'Gunakan email dengan domain @ui.ac.id.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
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
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirm,
                  enabled: !_busy,
                  obscureText: _obscure,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi kata sandi',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) => v != _password.text
                      ? 'Konfirmasi kata sandi tidak cocok.'
                      : null,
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
                  label: _busy ? 'Memproses...' : 'Daftar',
                  onPressed: _busy ? null : _submit,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _busy ? null : _openLogin,
                  child: const Text('Sudah punya akun? Masuk'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
