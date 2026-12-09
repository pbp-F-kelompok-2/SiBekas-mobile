import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../shared/widgets.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({required this.api, super.key});

  final ApiClient api;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int _refreshKey = 0;
  bool _submitting = false;

  // Daftar produk yang menunggu ulasan ("Menunggu ulasanmu").
  late Future<List<Map<String, dynamic>>> _pendingFuture;

  @override
  void initState() {
    super.initState();
    _pendingFuture = _loadPending();
  }

  /// Hanya user yang sudah login yang punya produk "menunggu ulasan".
  Future<List<Map<String, dynamic>>> _loadPending() {
    if (!widget.api.isLoggedIn) return Future.value(const []);
    return widget.api.eligibleReviewProducts();
  }

  /// Muat ulang dua bagian halaman: menunggu ulasan + ulasan yang kutulis.
  void _refreshReviews() {
    setState(() {
      _refreshKey++;
      _pendingFuture = _loadPending();
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<Map<String, dynamic>?> _reviewForm({
    required bool isEditing,
    required List<Map<String, dynamic>> products,
    int? initialProductId,
    int initialRating = 5,
    String initialComment = '',
  }) async {
    final formKey = GlobalKey<FormState>();
    final commentController = TextEditingController(text: initialComment);

    int selectedRating = initialRating;
    int? selectedProductId = initialProductId;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Edit Ulasan' : 'Tulis Ulasan'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isEditing) ...[
                    const Text(
                      'Pilih produk',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: selectedProductId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: products.map((product) {
                        return DropdownMenuItem<int>(
                          value: product['id'] as int,
                          child: Text(
                            product['name'] as String,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedProductId = value;
                        });
                      },
                      validator: (value) => value == null
                          ? 'Pilih produk terlebih dahulu.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                  ],
                  const Text(
                    'Berikan rating',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final star = index + 1;

                      return IconButton(
                        onPressed: () {
                          setDialogState(() {
                            selectedRating = star;
                          });
                        },
                        icon: Icon(
                          star <= selectedRating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: forest,
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  Center(child: Text('$selectedRating dari 5 bintang')),
                  const SizedBox(height: 16),
                  const Text(
                    'Komentar',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: commentController,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'Ceritakan pengalamanmu...',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Komentar tidak boleh kosong.';
                      }
                      if (value.trim().length > 500) {
                        return 'Maksimal 500 karakter.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;

                Navigator.pop(dialogContext, {
                  'productId': selectedProductId,
                  'rating': selectedRating,
                  'comment': commentController.text.trim(),
                });
              },
              child: Text(isEditing ? 'Simpan' : 'Kirim'),
            ),
          ],
        ),
      ),
    );

    // Jangan langsung dispose: animasi tutup dialog masih memakai controller ini.
    Future.delayed(
      const Duration(milliseconds: 500),
      commentController.dispose,
    );
    return result;
  }

  /// Dipanggil saat tombol "Tulis" pada satu produk ditekan.
  Future<void> _writeReview(Map<String, dynamic> product) async {
    if (_submitting) return;

    final result = await _reviewForm(
      isEditing: false,
      products: [product],
      initialProductId: product['id'] as int,
    );

    if (result == null || !mounted) return;

    setState(() => _submitting = true);

    try {
      await widget.api.createReview(
        productId: result['productId'] as int,
        rating: result['rating'] as int,
        comment: result['comment'] as String,
      );

      if (!mounted) return;

      _refreshReviews();
      _showMessage('Ulasan berhasil ditambahkan!');
    } catch (error) {
      _showMessage('Gagal menambahkan ulasan: $error');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _editReview(ReviewData review) async {
    final result = await _reviewForm(
      isEditing: true,
      products: const [],
      initialRating: review.rating,
      initialComment: review.comment,
    );

    if (result == null || !mounted) return;

    setState(() => _submitting = true);

    try {
      await widget.api.updateReview(
        reviewId: review.id,
        rating: result['rating'] as int,
        comment: result['comment'] as String,
      );

      if (!mounted) return;

      _refreshReviews();
      _showMessage('Ulasan berhasil diperbarui!');
    } catch (error) {
      _showMessage('Gagal mengedit ulasan: $error');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _deleteReview(ReviewData review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Ulasan?'),
        content: const Text('Ulasan yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);

    try {
      await widget.api.deleteReview(review.id);

      if (!mounted) return;

      _refreshReviews();
      _showMessage('Ulasan berhasil dihapus.');
    } catch (error) {
      _showMessage('Gagal menghapus ulasan: $error');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  // ----- Tampilan sesuai desain (Layout.pdf) -----

  /// Label kuning "ULASAN", judul besar, dan kalimat pengantar.
  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Transform.rotate(
          angle: -0.02,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: sun,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'ULASAN',
              style: TextStyle(
                color: forest,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Ulasan & rating',
          style: TextStyle(
            color: forest,
            fontFamily: 'Poppins',
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Bagikan pengalamanmu agar komunitas SiBekas makin tepercaya.',
          style: TextStyle(color: Color(0xFF615C51), height: 1.5),
        ),
      ],
    ),
  );

  /// Judul tiap bagian. [count] menampilkan lencana angka di sebelahnya.
  Widget _buildSectionTitle(String title, {int? count}) => Row(
    children: [
      Text(
        title,
        style: const TextStyle(
          color: forest,
          fontFamily: 'Poppins',
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      if (count != null) ...[
        const SizedBox(width: 8),
        Container(
          constraints: const BoxConstraints(minWidth: 24),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: kiwi,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: forest,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ],
  );

  /// Satu kartu produk di bagian "Menunggu ulasanmu".
  Widget _buildPendingCard(Map<String, dynamic> product) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFF3E3C8)),
    ),
    child: Row(
      children: [
        // Kotak "FOTO" (placeholder, API eligible belum mengirim gambar).
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFFE1EBB5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.menu_book_outlined, color: forest, size: 22),
              SizedBox(height: 2),
              Text(
                'FOTO',
                style: TextStyle(
                  color: forest,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            product['name'] as String,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: _submitting ? null : () => _writeReview(product),
          icon: const Icon(Icons.star_outline, size: 18),
          label: const Text('Tulis'),
          style: FilledButton.styleFrom(
            backgroundColor: lime,
            foregroundColor: Colors.black,
          ),
        ),
      ],
    ),
  );

  /// Bagian "Menunggu ulasanmu": memuat produk dari pesanan selesai.
  Widget _buildPendingSection() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _pendingFuture,
    builder: (context, snapshot) {
      final products = snapshot.data ?? const <Map<String, dynamic>>[];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSectionTitle(
            'Menunggu ulasanmu',
            count: snapshot.hasData ? products.length : null,
          ),
          const SizedBox(height: 12),
          if (snapshot.connectionState != ConnectionState.done)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (snapshot.hasError)
            MessagePanel(
              snapshot.error.toString(),
              icon: Icons.wifi_off_rounded,
              action: FilledButton(
                onPressed: _refreshReviews,
                child: const Text('Coba lagi'),
              ),
            )
          else if (products.isEmpty)
            const MessagePanel(
              'Belum ada pesanan selesai yang menunggu ulasan.',
              icon: Icons.check_circle_outline,
            )
          else
            ...products.map(_buildPendingCard),
        ],
      );
    },
  );

  /// Tampilan kosong untuk "Ulasan yang kutulis".
  Widget _buildEmptyReviews() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFE1EDE4)),
    ),
    child: Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD966),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.speaker_notes_off_outlined,
            color: forest,
            size: 38,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Belum ada ulasan',
          style: TextStyle(
            color: forest,
            fontFamily: 'Poppins',
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Ulasanmu akan tampil di sini dan di halaman produk terkait.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF615C51), height: 1.5),
        ),
      ],
    ),
  );

  /// Kartu satu ulasan. Tombol edit/hapus hanya muncul di ulasan milik sendiri.
  Widget _buildReviewCard(ReviewData review, {required bool mine}) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            review.productName,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var star = 1; star <= 5; star++)
                Icon(
                  star <= review.rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 20,
                  color: forest,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(review.comment),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '@${review.username}'
                  '${review.edited ? ' • diedit' : ''}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              if (mine) ...[
                IconButton(
                  tooltip: 'Edit ulasan',
                  onPressed: _submitting ? null : () => _editReview(review),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Hapus ulasan',
                  onPressed: _submitting ? null : () => _deleteReview(review),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _buildHeader(),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.api.isLoggedIn) ...[
              _buildPendingSection(),
              const SizedBox(height: 28),
              _buildSectionTitle('Ulasan yang kutulis'),
              const SizedBox(height: 12),
              if (_submitting) const LinearProgressIndicator(),
              PagedList<ReviewData>(
                key: ValueKey('mine-$_refreshKey'),
                load: (page) => widget.api.page(
                  'reviews/',
                  ReviewData.fromJson,
                  page: page,
                  query: {'mine': 'true'},
                ),
                emptyMessage: 'Kamu belum memiliki ulasan.',
                emptyWidget: _buildEmptyReviews(),
                itemBuilder: (review) => _buildReviewCard(review, mine: true),
              ),
            ] else ...[
              // Tamu (belum login) hanya melihat ulasan dari komunitas.
              _buildSectionTitle('Ulasan komunitas'),
              const SizedBox(height: 12),
              PagedList<ReviewData>(
                load: (page) => widget.api.page(
                  'reviews/',
                  ReviewData.fromJson,
                  page: page,
                ),
                emptyMessage:
                    'Belum ada ulasan. Ulasan dari website akan tampil di sini.',
                itemBuilder: (review) => _buildReviewCard(review, mine: false),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
