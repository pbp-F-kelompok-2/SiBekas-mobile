import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../models/models.dart';
import '../product/my_products_section.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    required this.api,
    required this.profile,
    super.key,
  });
  final ApiClient api;
  final ProfileData profile;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _fullName = TextEditingController(text: widget.profile.fullName),
      _faculty = TextEditingController(text: widget.profile.faculty),
      _studentId = TextEditingController(text: widget.profile.studentId),
      _phone = TextEditingController(text: widget.profile.phone),
      _address = TextEditingController(text: widget.profile.address),
      _bio = TextEditingController(text: widget.profile.bio);
  bool _busy = false;
  String? _error;

  String? _required(String? v, String message) =>
      v == null || v.trim().isEmpty ? message : null;

  String? _validateStudentId(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'NPM tidak boleh kosong.';
    if (!RegExp(r'^\d+$').hasMatch(value)) {
      return 'NPM hanya boleh berisi angka.';
    }
    if (value.length != 10) {
      return 'NPM harus memiliki tepat 10 digit.';
    }
    return null;
  }

  String? _validatePhone(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Nomor telepon tidak boleh kosong.';
    if (!RegExp(r'^[0-9+\- ]+$').hasMatch(value)) {
      return 'Hanya boleh berisi angka, +, - atau spasi.';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '').length;
    if (digits < 8 || digits > 15) return 'Nomor telepon harus 8-15 digit.';
    return null;
  }

  String? _validateName(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Nama lengkap tidak boleh kosong.';
    if (!RegExp(r'\p{L}', unicode: true).hasMatch(value)) {
      return 'Nama lengkap harus mengandung huruf.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await widget.api.updateProfile({
        'full_name': _fullName.text.trim(),
        'faculty': _faculty.text.trim(),
        'student_id': _studentId.text.trim(),
        'phone_number': _phone.text.trim(),
        'address': _address.text.trim(),
        'bio': _bio.text.trim(),
      });
      if (mounted) Navigator.pop(context, updated);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    for (final c in [_fullName, _faculty, _studentId, _phone, _address, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ubah profil')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _fullName,
                    enabled: !_busy,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 150,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      counterText: '',
                    ),
                    validator: _validateName,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _faculty,
                    enabled: !_busy,
                    textInputAction: TextInputAction.next,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Fakultas',
                      counterText: '',
                    ),
                    validator: (v) =>
                        _required(v, 'Fakultas tidak boleh kosong.'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _studentId,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    maxLength: 20,
                    decoration: const InputDecoration(
                      labelText: 'NPM',
                      counterText: '',
                    ),
                    validator: _validateStudentId,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phone,
                    enabled: !_busy,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    maxLength: 20,
                    decoration: const InputDecoration(
                      labelText: 'Nomor Telepon',
                      counterText: '',
                    ),
                    validator: _validatePhone,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _address,
                    enabled: !_busy,
                    minLines: 3,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      labelText: 'Alamat',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) =>
                        _required(v, 'Alamat tidak boleh kosong.'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _bio,
                    enabled: !_busy,
                    minLines: 3,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      labelText: 'Tentang Saya (opsional)',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(_busy ? 'Menyimpan...' : 'Simpan perubahan'),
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
