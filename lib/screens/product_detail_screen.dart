import 'package:flutter/material.dart';
import 'package:project_3/services/api_service.dart';
import 'package:project_3/screens/order_summary_screen.dart';
import 'package:project_3/screens/cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final int productId;
  final Map<String, dynamic> user;

  const ProductDetailScreen({
    super.key,
    required this.productId,
    required this.user,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  static const Color _teal = Color(0xFF1A6B6B);
  Map<String, dynamic>? _product;

  @override
  void initState() {
    super.initState();
    _loadProduct();
  }

  Future<void> _loadProduct() async {
    try {
      // ✅ SESUDAH — pakai API
      final product = await ApiService.getProductById(widget.productId);
      setState(() => _product = product);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Gagal memuat produk. Periksa koneksi!'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  String _formatPrice(int price) {
    return 'Rp ${price.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        )}';
  }

  Future<void> _addToCart() async {
    final stok = _product?['stock'] ?? 0;
    if (stok <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Maaf, stok produk ini habis!'),
            backgroundColor: Colors.red),
      );
      return;
    }

    try {
      // ✅ SESUDAH — pakai API (tidak perlu kirim user_id, diambil dari token)
      await ApiService.addToCart(widget.productId, 1);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produk berhasil ditambahkan ke keranjang!'),
            backgroundColor: _teal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Gagal menambahkan ke keranjang!'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  void _buyNow() {
    if (_product == null) return;
    final stok = _product?['stock'] ?? 0;
    if (stok <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Maaf, stok produk ini habis!'),
            backgroundColor: Colors.red),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderSummaryScreen(
          user: widget.user,
          cartItems: [
            {
              'product_id': _product!['id'],
              'name': _product!['name'],
              'price': _product!['price'],
              'quantity': 1,
              'image_url': _product!['image_url'],
              'stock': _product!['stock'],
              'selected': 1,
            }
          ],
          totalAmount: _product!['price'] as int,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_product == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    final stok = _product!['stock'] as int? ?? 0;
    final isStokHabis = stok <= 0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text(
          'TOKO YAYANG',
          style: TextStyle(
            color: Color(0xFF1A6B6B),
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined, color: _teal),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => CartScreen(user: widget.user)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: _teal),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Gambar + overlay nama & harga ──────
            Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 280,
                  child: _product!['image_url'] != null &&
                          (_product!['image_url'] as String).isNotEmpty
                      ? Image.network(
                          _product!['image_url'],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: Colors.grey[200],
                            child: const Icon(Icons.image_not_supported,
                                size: 80),
                          ),
                        )
                      : Container(
                          color: Colors.grey[200],
                          child: const Icon(Icons.image_not_supported,
                              size: 80, color: Colors.grey),
                        ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          // ignore: deprecated_member_use
                          Colors.black.withOpacity(0.75),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _product!['name'],
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          _formatPrice(_product!['price'] as int),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // ── Tombol Aksi ───────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isStokHabis ? null : _addToCart,
                      icon: const Icon(Icons.shopping_cart_outlined, size: 16),
                      label: const Text('Keranjang'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _teal,
                        side: BorderSide(
                            color: isStokHabis ? Colors.grey : _teal),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isStokHabis ? null : _buyNow,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isStokHabis ? Colors.grey : _teal,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      child: Text(
                        isStokHabis ? 'Stok Habis' : 'Beli Sekarang',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ── Deskripsi Produk ──────────────────
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Deskripsi Produk',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (_product!['image_url'] != null &&
                      (_product!['image_url'] as String).isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        _product!['image_url'],
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  const SizedBox(height: 12),
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                          color: Colors.black87, fontSize: 13),
                      children: [
                        TextSpan(
                          text:
                              '${_product!['name']} Berkualitas – ${_formatPrice(_product!['price'] as int)} / ${_product!['unit']}\n\n',
                          style:
                              const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: _product!['description'] ?? ''),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_product!['specifications'] != null) ...[
                    const Text('Spesifikasi Produk:',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(_product!['specifications'],
                        style:
                            const TextStyle(fontSize: 13, height: 1.6)),
                    const SizedBox(height: 16),
                  ],
                  if (_product!['advantages'] != null) ...[
                    const Text('Keunggulan:',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    ...(_product!['advantages'] as String).split('\n').map(
                          (line) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• ',
                                    style: TextStyle(fontSize: 13)),
                                Expanded(
                                  child: Text(line,
                                      style:
                                          const TextStyle(fontSize: 13)),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}