import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.api,
    this.onOpenOrders,
    this.onOpenReviews,
    super.key,
  });
  final ApiClient api;

  /// Dipanggil saat angka Pesanan/Ulasan diketuk. Null = tidak bisa diklik.
  final VoidCallback? onOpenOrders, onOpenReviews;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _version = 0;
  int _favVersion = 0;
  int _tab = 1; // 0 Toko, 1 Favorit, 2 Ulasan saya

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

  Widget _tabContent() {
    switch (_tab) {
      case 0:
        return const MessagePanel(
          'Etalase toko akan tersedia setelah modul Product selesai.',
          icon: Icons.storefront_outlined,
        );
      case 2:
        return PagedList<ReviewData>(
          key: const ValueKey('my-reviews'),
          load: (page) => widget.api.page(
            'reviews/',
            ReviewData.fromJson,
            page: page,
            query: const {'mine': 'true'},
          ),
          emptyMessage: 'Kamu belum menulis ulasan.',
          itemBuilder: (review) => _ReviewCard(review: review),
        );
      default:
        return PagedList<Product>(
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
        );
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: RemoteContent<ProfileData>(
          key: ValueKey(_version),
          load: widget.api.profile,
          builder: (profile) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProfileHeader(profile: profile),
              const SizedBox(height: 16),
              Row(
                children: [
                  _StatTile(
                    'Pesanan',
                    profile.totalOrders,
                    onTap: widget.onOpenOrders,
                  ),
                  const SizedBox(width: 8),
                  _StatTile('Listing', profile.totalListings), // belum ada toko
                  const SizedBox(width: 8),
                  _StatTile(
                    'Ulasan',
                    profile.totalReviews,
                    onTap: widget.onOpenReviews,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _ContactCard(profile: profile),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _edit(profile),
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Ubah profil'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                      label: const Text('Keluar'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _Tabs(
                labels: [
                  'Toko (${profile.totalListings})',
                  'Favorit',
                  'Ulasan (${profile.totalReviews})',
                ],
                selected: _tab,
                onSelect: (i) => setState(() => _tab = i),
              ),
              _tabContent(),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _deleteAccount,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                child: const Text('Hapus akun'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});
  final ProfileData profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = profile.fullName.isEmpty ? profile.username : profile.fullName;
    final subtitle = profile.isStaff
        ? 'Petugas kampus'
        : [
            profile.faculty.isEmpty ? 'Fakultas belum diisi' : profile.faculty,
            if (profile.studentId.isNotEmpty) profile.studentId,
          ].join(' · ');
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 112,
          height: 112,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: kiwi.withValues(alpha: 0.45),
            shape: BoxShape.circle,
          ),
          child: Text(
            name.characters.first.toUpperCase(),
            style: theme.textTheme.displaySmall?.copyWith(
              color: forest,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          name,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: forest,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text('@${profile.username}', textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(subtitle, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Text(
          profile.bio.isEmpty
              ? 'Belum ada deskripsi tentang saya.'
              : profile.bio,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value, {this.onTap});
  final String label;
  final int value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Material(
        color: const Color(0xFFF5EEDC),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                Text(
                  '$value',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: forest,
                    fontWeight: FontWeight.w800,
                    decoration: onTap == null ? null : TextDecoration.underline,
                  ),
                ),
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.profile});
  final ProfileData profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String orEmpty(String v) => v.isEmpty ? 'Belum diisi' : v;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final row in [
              ('Email', profile.email),
              ('Telepon', orEmpty(profile.phone)),
              ('Alamat', orEmpty(profile.address)),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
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
          ],
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFE5DFCF))),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => onSelect(i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: i == selected ? forest : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    color: i == selected ? forest : const Color(0xFF615C51),
                    fontWeight: i == selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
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

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});
  final ReviewData review;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(review.productName),
      subtitle: Text(
        '${'★' * review.rating}${'☆' * (5 - review.rating)}'
        '${review.comment.isEmpty ? '' : '\n${review.comment}'}'
        '${review.edited ? '\n(diedit)' : ''}',
      ),
      isThreeLine: review.comment.isNotEmpty,
    ),
  );
}
