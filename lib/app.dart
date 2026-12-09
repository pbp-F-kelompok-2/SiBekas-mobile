import 'package:flutter/material.dart';
import 'core/api_client.dart';
import 'core/theme.dart';
import 'features/auth/login_screen.dart';
import 'features/product/product_form_screen.dart';
import 'features/product/product_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/cart/cart_login_prompt.dart';
import 'features/cart/cart_screen.dart';
import 'features/order/order_screen.dart';
import 'features/review/review_screen.dart';
import 'shared/footer.dart';
import 'shared/widgets.dart';
import 'features/auth/auth_flow.dart';

class SiBekasApp extends StatelessWidget {
  const SiBekasApp({required this.api, super.key});
  final ApiClient api;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SiBekas',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: AuthGate(api: api),
  );
}

class AppShell extends StatefulWidget {
  const AppShell({required this.api, super.key});
  final ApiClient api;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Urutan tab di navbar bawah.
  static const _catalogTab = 0;
  static const _cartTab = 1;
  static const _orderTab = 2;
  static const _reviewTab = 3;
  static const _profileTab = 4;

  static const _titles = [
    'Temukan barangmu',
    'Keranjang saya',
    'Pesanan saya',
    'Cerita pembeli',
    'Profil saya',
  ];

  // Posisi tombol "Jual" di navbar bawah. Tombol ini bukan tab,
  // melainkan membuka form jual barang.
  static const _sellNavIndex = 2;

  int _selected = _catalogTab;
  // Dinaikkan setelah barang baru tersimpan supaya katalog dimuat ulang.
  int _refreshCount = 0;
  bool _loggingOut = false;

  void _openTab(int index) {
    setState(() {
      _selected = index;
    });
  }

  /// Navbar bawah punya satu tombol tambahan (Jual) di tengah,
  /// jadi posisi setelahnya bergeser satu dari nomor tab.
  void _onNavTap(int index) {
    if (index == _sellNavIndex) {
      _openSellForm();
    } else if (index > _sellNavIndex) {
      _openTab(index - 1);
    } else {
      _openTab(index);
    }
  }

  /// Membuka form jual barang. Pengunjung yang belum login diarahkan
  /// ke halaman masuk dulu.
  Future<void> _openSellForm() async {
    if (!widget.api.isLoggedIn) {
      _login();
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      final categories = await widget.api.categories();
      if (!mounted) return;
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ProductFormScreen(api: widget.api, categories: categories),
        ),
      );
      if (saved == true && mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Produk berhasil disimpan.')),
        );
        setState(() {
          _selected = _catalogTab;
          _refreshCount++;
        });
      }
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _login() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => LoginScreen(api: widget.api),
      ),
    );
  }

  Future<void> _logout() async {
    setState(() {
      _loggingOut = true;
    });
    try {
      await widget.api.logout();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) {
        setState(() {
          _loggingOut = false;
        });
      }
    }
  }

  /// Ikon keranjang dengan angka jumlah barang di pojoknya.
  Widget _buildCartIcon(int count) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      backgroundColor: orange,
      child: const Icon(Icons.shopping_bag_outlined),
    );
  }

  /// Tombol bulat di header (keranjang dan menu).
  Widget _buildHeaderButton({
    required String tooltip,
    required Widget icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFF3E3C8)),
      ),
      child: IconButton(tooltip: tooltip, onPressed: onPressed, icon: icon),
    );
  }

  /// Logo SiBekas: kotak hijau muda berisi daun, sama seperti di website.
  Widget _buildLogo() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: lime,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: forest, width: 2),
            boxShadow: const [BoxShadow(color: forest, offset: Offset(2, 2))],
          ),
          child: const Icon(Icons.eco_outlined, size: 20, color: forest),
        ),
        const SizedBox(width: 10),
        const Text(
          'SiBekas',
          style: TextStyle(
            color: forest,
            fontFamily: 'Poppins',
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
      ],
    );
  }

  /// Satu baris menu di sidebar. Menutup sidebar lalu pindah ke tab tujuan.
  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required int tab,
    Widget? trailing,
  }) {
    final isActive = _selected == tab;
    return ListTile(
      leading: Icon(icon, color: isActive ? orange : forest),
      title: Text(
        label,
        style: TextStyle(
          color: isActive ? orange : forest,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: trailing,
      onTap: () {
        Navigator.pop(context);
        _openTab(tab);
      },
    );
  }

  /// Menu samping yang dibuka dari tombol garis tiga.
  Widget _buildDrawer(ApiClient api) {
    return Drawer(
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFFFFF8EC)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildLogo(),
                const SizedBox(height: 12),
                Text(
                  api.isLoggedIn
                      ? 'Halo, ${api.username}'
                      : 'Barang lama, cerita baru',
                  style: const TextStyle(color: forest),
                ),
              ],
            ),
          ),
          _buildDrawerItem(
            icon: Icons.search,
            label: 'Katalog',
            tab: _catalogTab,
          ),
          _buildDrawerItem(
            icon: Icons.shopping_bag_outlined,
            label: 'Keranjang',
            tab: _cartTab,
            trailing: api.cartCount > 0
                ? Badge(
                    label: Text('${api.cartCount}'),
                    backgroundColor: orange,
                  )
                : null,
          ),
          ListTile(
            leading: const Icon(Icons.storefront_outlined, color: forest),
            title: const Text(
              'Jual barang',
              style: TextStyle(color: forest, fontWeight: FontWeight.w600),
            ),
            onTap: () {
              Navigator.pop(context);
              _openSellForm();
            },
          ),
          _buildDrawerItem(
            icon: Icons.receipt_long_outlined,
            label: 'Pesanan',
            tab: _orderTab,
          ),
          _buildDrawerItem(
            icon: Icons.star_outline,
            label: 'Ulasan',
            tab: _reviewTab,
          ),
          _buildDrawerItem(
            icon: Icons.person_outline,
            label: 'Profil',
            tab: _profileTab,
          ),
          const Divider(),
          if (api.isLoggedIn)
            ListTile(
              leading: const Icon(Icons.logout, color: forest),
              title: const Text('Keluar'),
              enabled: !_loggingOut,
              onTap: () {
                Navigator.pop(context);
                _logout();
              },
            )
          else
            ListTile(
              leading: const Icon(Icons.login, color: forest),
              title: const Text('Masuk'),
              onTap: () {
                Navigator.pop(context);
                _login();
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.api,
    builder: (context, _) {
      final api = widget.api;
      final needsLogin =
          {_cartTab, _orderTab, _profileTab}.contains(_selected) &&
          !api.isLoggedIn;
      final screen = needsLogin && _selected == _cartTab
          ? CartLoginPrompt(onLogin: _login)
          : needsLogin
          ? MessagePanel(
              'Masuk untuk membuka ${_titles[_selected].toLowerCase()}.',
              icon: Icons.lock_outline,
              action: FilledButton(
                onPressed: _login,
                child: const Text('Masuk ke akun'),
              ),
            )
          : switch (_selected) {
              _catalogTab => ProductScreen(api: api),
              _cartTab => CartScreen(
                api: api,
                onOpenCatalog: () => _openTab(_catalogTab),
              ),
              _orderTab => OrderScreen(api: api),
              _reviewTab => ReviewScreen(api: api),
              _ => ProfileScreen(
                api: api,
                onOpenOrders: () => _openTab(_orderTab),
                onOpenReviews: () => _openTab(_reviewTab),
                onSell: _openSellForm,
              ),
            };
      // Tinggi layar dikurangi header, navbar bawah, dan tepi sistem.
      final media = MediaQuery.of(context);
      final pageHeight =
          media.size.height -
          media.padding.top -
          media.padding.bottom -
          kToolbarHeight -
          kBottomNavigationBarHeight;
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: _buildLogo(),
          actions: [
            _buildHeaderButton(
              tooltip: 'Buka keranjang',
              icon: _buildCartIcon(api.cartCount),
              onPressed: () => _openTab(_cartTab),
            ),
            Builder(
              builder: (context) => _buildHeaderButton(
                tooltip: 'Menu',
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openEndDrawer(),
              ),
            ),
            const SizedBox(width: 4),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: Color(0xFFF3E3C8)),
          ),
        ),
        endDrawer: _buildDrawer(api),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SingleChildScrollView(
                key: ValueKey('$_selected-${api.username}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Isi halaman dibuat minimal setinggi layar, supaya di
                    // halaman yang isinya pendek footer tidak ikut naik.
                    ConstrainedBox(
                      constraints: BoxConstraints(minHeight: pageHeight),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (needsLogin && _selected != _cartTab)
                            ModuleHeader(
                              _titles[_selected],
                              'Satu akun untuk aplikasi mobile dan website SiBekas.',
                            ),
                          KeyedSubtree(
                            key: ValueKey(
                              'screen-$_selected-${api.username}-$_refreshCount',
                            ),
                            child: screen,
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                    SiBekasFooter(
                      onOpenCatalog: () => _openTab(_catalogTab),
                      onOpenCart: () => _openTab(_cartTab),
                      onOpenProfile: () => _openTab(_profileTab),
                      onOpenOrders: () => _openTab(_orderTab),
                      onOpenReviews: () => _openTab(_reviewTab),
                      onSell: _openSellForm,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFF3E3C8))),
          ),
          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            elevation: 0,
            currentIndex: _selected >= _sellNavIndex
                ? _selected + 1
                : _selected,
            selectedItemColor: orange,
            unselectedItemColor: forest,
            selectedFontSize: 11,
            unselectedFontSize: 11,
            onTap: _onNavTap,
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.search),
                label: 'Katalog',
              ),
              BottomNavigationBarItem(
                icon: _buildCartIcon(api.cartCount),
                label: 'Keranjang',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.storefront_outlined),
                label: 'Jual',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                label: 'Pesanan',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.star_outline),
                label: 'Ulasan',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: 'Profil',
              ),
            ],
          ),
        ),
      );
    },
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({required this.api, super.key});
  final ApiClient api;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: api,
    builder: (context, _) =>
        api.isLoggedIn ? AppShell(api: api) : AuthFlow(api: api),
  );
}
