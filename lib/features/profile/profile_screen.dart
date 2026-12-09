import 'package:flutter/material.dart';
import 'package:sibekas_mobile/features/product/my_products_section.dart';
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
  // Diubah setiap kali daftar favorit perlu dimuat ulang.
  int _favVersion = 0;

  Future<void> _removeFavorite(Product product) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.api.removeFavorite(product.id);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }
    if (!mounted) return;
    setState(() => _favVersion++);
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Produk dihapus dari favorit.'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () async {
            try {
              await widget.api.addFavorite(product.id);
              if (mounted) setState(() => _favVersion++);
            } catch (error) {
              messenger.showSnackBar(SnackBar(content: Text(error.toString())));
            }
          },
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.api.logout();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _deleteAccount() async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus akun?'),
        content: const Text(
          'Akun kamu akan dihapus secara permanen. Akun yang memiliki '
          'riwayat pesanan tidak dapat dihapus agar catatan transaksi tetap tersedia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus akun'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteAccount();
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
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Column(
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
                    onDelete: _deleteAccount,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Barang favorit',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  PagedList<Product>(
                    key: ValueKey('favorites-$_favVersion'),
                    load: (page) => widget.api.page(
                      'profile/favorites/',
                      Product.fromJson,
                      page: page,
                    ),
                    emptyMessage:
                        'Belum ada barang favorit. Barang yang kamu simpan sebagai favorit akan muncul di sini.',
                    itemBuilder: (product) => _FavoriteCard(
                      product: product,
                      onRemove: () => _removeFavorite(product),
                    ),
                  ),
                  const SizedBox(height: 16),
                  MyProductsSection(api: widget.api),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.onEdit,
    required this.onLogout,
    required this.onDelete,
  });
  final ProfileData profile;
  final VoidCallback onEdit, onLogout, onDelete;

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
            const SizedBox(height: 16),
            Row(
              children: [
                _StatTile('Pesanan', profile.totalOrders),
                const SizedBox(width: 8),
                _StatTile('Listing', profile.totalListings),
                const SizedBox(width: 8),
                _StatTile('Ulasan', profile.totalReviews),
              ],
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
            const SizedBox(height: 8),
            TextButton(
              onPressed: onDelete,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              child: const Text('Hapus akun'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({required this.product, required this.onRemove});
  final Product product;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ProductImage(product.imageUrl, size: 72),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rupiah(product.price),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: forest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${product.category} · ${product.condition}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Hapus dari favorit',
              onPressed: onRemove,
              icon: const Icon(Icons.favorite, color: forest),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value);
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5EEDC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: theme.textTheme.titleLarge?.copyWith(
                color: forest,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
