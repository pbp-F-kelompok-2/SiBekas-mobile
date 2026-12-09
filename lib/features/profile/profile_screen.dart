import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';
import 'edit_profile_screen.dart';
import '../cart/add_to_cart_button.dart';
import '../product/favorite_button.dart';
import '../product/my_products_section.dart';

const _ink = Color(0xFF1F2A1F);
const _muted = Color(0xFF615C51);
const _cream = Color(0xFFF6EEDC);
const _danger = Color(0xFFD32F2F);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.api,
    this.onOpenOrders,
    this.onOpenReviews,
    this.onSell,
    super.key,
  });
  final ApiClient api;

  /// Dipanggil saat angka Pesanan/Ulasan diketuk. Null = tidak bisa diklik.
  final VoidCallback? onOpenOrders, onOpenReviews;

  /// Membuka form jual barang (dipasang oleh AppShell).
  final VoidCallback? onSell;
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
            style: FilledButton.styleFrom(backgroundColor: _danger),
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
        return MyProductsSection(api: widget.api);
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
            onTap: () => _showProduct(product),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            const _PageTitle(),
            const SizedBox(height: 16),
            RemoteContent<ProfileData>(
              key: ValueKey(_version),
              load: widget.api.profile,
              builder: (profile) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _BrutalCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProfileHeader(profile: profile),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            _StatTile(
                              'Pesanan',
                              profile.totalOrders,
                              onTap: widget.onOpenOrders,
                            ),
                            const SizedBox(width: 10),
                            _StatTile(
                              'Listing',
                              profile.totalListings,
                              onTap: () => setState(() => _tab = 0),
                            ),
                            const SizedBox(width: 10),
                            _StatTile(
                              'Ulasan',
                              profile.totalReviews,
                              onTap: widget.onOpenReviews,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _InfoRow('Email', profile.email),
                        _InfoRow('Telepon', profile.phone),
                        _InfoRow('Alamat', profile.address),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _PillButton(
                                label: 'Ubah profil',
                                icon: Icons.edit_outlined,
                                onPressed: () => _edit(profile),
                              ),
                            ),
                            if (widget.onSell != null) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: _PillButton(
                                  label: 'Tambah produk',
                                  icon: Icons.add,
                                  variant: _PillVariant.primary,
                                  onPressed: widget.onSell,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: _PillButton(
                                label: 'Keluar',
                                icon: Icons.logout,
                                onPressed: _logout,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _PillButton(
                                label: 'Hapus akun',
                                icon: Icons.delete_outline,
                                variant: _PillVariant.danger,
                                onPressed: _deleteAccount,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _Tabs(
                    labels: [
                      'Toko (${profile.totalListings})',
                      'Favorit',
                      'Ulasan (${profile.totalReviews})',
                    ],
                    selected: _tab,
                    onSelect: (i) => setState(() => _tab = i),
                  ),
                  const SizedBox(height: 12),
                  _tabContent(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _showProduct(Product product) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (context) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: ProductImage(product.imageUrl, size: 180)),
              const SizedBox(height: 20),
              Text(
                product.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                rupiah(product.price),
                style: const TextStyle(
                  color: forest,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${product.category} • ${product.condition} • Stok ${product.stock}',
              ),
              const SizedBox(height: 8),
              Text('Dijual oleh ${product.seller}'),
              const SizedBox(height: 16),
              Text(product.description),
              const SizedBox(height: 24),
              FavoriteButton(api: widget.api, product: product),
              if (product.seller != widget.api.username) ...[
                const SizedBox(height: 16),
                AddToCartButton(api: widget.api, product: product),
              ],
            ],
          ),
        ),
      ).whenComplete(() {
        if (mounted) setState(() => _favVersion++);
      });
}

/// Kartu putih dengan border forest dan bayangan tegas, seperti di website.
class _BrutalCard extends StatelessWidget {
  const _BrutalCard({
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(right: 5, bottom: 5),
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: forest, width: 1.5),
      boxShadow: const [BoxShadow(color: forest, offset: Offset(5, 5))],
    ),
    child: child,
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
        Container(
          width: 104,
          height: 104,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: lime,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: forest, width: 2),
            boxShadow: const [BoxShadow(color: forest, offset: Offset(3, 3))],
          ),
          child: Text(
            name.characters.first.toUpperCase(),
            style: const TextStyle(
              color: forest,
              fontFamily: 'Poppins',
              fontSize: 48,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: forest,
            fontFamily: 'Poppins',
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        Text(
          '@${profile.username}',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: _muted),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: _muted),
        ),
        const SizedBox(height: 14),
        Text(
          profile.bio.isEmpty
              ? 'Belum ada deskripsi tentang saya.'
              : profile.bio,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: _ink),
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
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: _cream,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text(
                '$value',
                style: TextStyle(
                  color: forest,
                  fontFamily: 'Poppins',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  decoration: onTap == null ? null : TextDecoration.underline,
                  decorationColor: forest,
                  decorationThickness: 2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: _muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: _muted),
          ),
          const SizedBox(height: 2),
          Text(
            value.isEmpty ? 'Belum diisi' : value,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

enum _PillVariant { primary, outline, danger }

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.variant = _PillVariant.outline,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final _PillVariant variant;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      _PillVariant.primary => (forest, Colors.white, forest),
      _PillVariant.outline => (Colors.white, forest, forest),
      _PillVariant.danger => (Colors.white, _danger, _danger),
    };
    final shadowed = variant != _PillVariant.danger;
    return Padding(
      padding: const EdgeInsets.only(right: 3, bottom: 7, top: 4),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: 1.2),
          boxShadow: shadowed
              ? const [BoxShadow(color: forest, offset: Offset(2, 3))]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: fg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
      border: Border(bottom: BorderSide(color: Color(0xFFE5DFCF), width: 1.5)),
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
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    color: i == selected ? forest : _muted,
                    fontSize: 13.5,
                    fontWeight: i == selected
                        ? FontWeight.w800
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
  const _FavoriteCard({
    required this.product,
    required this.onTap,
    required this.onRemove,
  });
  final Product product;
  final VoidCallback onTap, onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _BrutalCard(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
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
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rupiah(product.price),
                    style: const TextStyle(
                      color: forest,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${product.category} · ${product.condition}',
                    style: theme.textTheme.bodySmall?.copyWith(color: _muted),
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _BrutalCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            review.productName,
            style: theme.textTheme.titleMedium?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${'★' * review.rating}${'☆' * (5 - review.rating)}'
            '${review.edited ? '  (diedit)' : ''}',
            style: const TextStyle(color: Color(0xFFE59A00)),
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(review.comment, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class _PageTitle extends StatelessWidget {
  const _PageTitle();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFCB2E),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'AKUN',
          style: TextStyle(
            color: _ink,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ),
      const SizedBox(height: 10),
      const Text(
        'Profil saya',
        style: TextStyle(
          color: forest,
          fontFamily: 'Poppins',
          fontSize: 34,
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
        ),
      ),
    ],
  );
}
