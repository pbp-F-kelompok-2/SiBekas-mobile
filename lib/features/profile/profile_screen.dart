import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({required this.api, super.key});
  final ApiClient api;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Diubah setiap kali profil perlu dimuat ulang.
  int _version = 0;

  Future<void> _logout() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.api.logout();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _edit(ProfileData profile) async {
    final messenger = ScaffoldMessenger.of(context);
    final updated = await Navigator.push<ProfileData>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(api: widget.api, profile: profile),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() => _version++);
    messenger.showSnackBar(
      const SnackBar(content: Text('Profil berhasil diperbarui!')),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ModuleHeader(
        'Profil saya.',
        'Kenalan, terhubung, dan mulai belanja dengan lebih bijak.',
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: RemoteContent<ProfileData>(
          key: ValueKey(_version),
          load: widget.api.profile,
          builder: (profile) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProfileCard(
                profile: profile,
                onEdit: () => _edit(profile),
                onLogout: _logout,
              ),
              const SizedBox(height: 12),
              Text(
                'Barang favorit',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              PagedList<Product>(
                load: (page) => widget.api.page(
                  'profile/favorites/',
                  Product.fromJson,
                  page: page,
                ),
                emptyMessage:
                    'Belum ada barang favorit. Barang yang kamu simpan sebagai favorit akan muncul di sini.',
                itemBuilder: (product) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.favorite_outline, color: forest),
                    title: Text(product.name),
                    subtitle: Text(rupiah(product.price)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.onEdit,
    required this.onLogout,
  });
  final ProfileData profile;
  final VoidCallback onEdit, onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = profile.fullName.isEmpty
        ? profile.username
        : profile.fullName;
    final initial = displayName.characters.first.toUpperCase();
    String orEmpty(String value) => value.isEmpty ? 'Belum diisi' : value;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: kiwi,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: forest, width: 2),
                ),
                child: Text(
                  initial,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: forest,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              displayName,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            Text('@${profile.username}', textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              profile.isStaff
                  ? 'Petugas kampus'
                  : (profile.faculty.isEmpty
                        ? 'Fakultas belum diisi'
                        : profile.faculty),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              profile.bio.isEmpty
                  ? 'Belum ada deskripsi tentang saya.'
                  : profile.bio,
              textAlign: TextAlign.center,
            ),
            const Divider(height: 32),
            for (final row in [
              ('NPM', orEmpty(profile.studentId)),
              ('Email', profile.email),
              ('Telepon', orEmpty(profile.phone)),
              ('Alamat', orEmpty(profile.address)),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.$1, style: theme.textTheme.bodySmall),
                    Text(
                      row.$2,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Ubah profil'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
