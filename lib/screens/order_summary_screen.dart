import 'package:flutter/material.dart';
import 'package:project_3/database/database_helper.dart';
import 'package:project_3/screens/payment_success_screen.dart';
import 'package:project_3/screens/qris_payment_screen.dart';

class OrderSummaryScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final List<Map<String, dynamic>> cartItems;
  final int totalAmount;

  const OrderSummaryScreen({
    super.key,
    required this.user,
    required this.cartItems,
    required this.totalAmount,
  });

  @override
  State<OrderSummaryScreen> createState() => _OrderSummaryScreenState();
}

class _OrderSummaryScreenState extends State<OrderSummaryScreen> {
  static const Color _teal = Color(0xFF1A6B6B);
  String _selectedPayment = 'COD';
  bool _isLoading = false;
  late List<Map<String, dynamic>> _items;

  @override
  void initState() {
    super.initState();
    _items = widget.cartItems
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  int get _totalAmount => _items.fold(
        0,
        (sum, item) =>
            sum + (item['price'] as int) * (item['quantity'] as int),
      );

  int get _totalQty =>
      _items.fold(0, (sum, item) => sum + (item['quantity'] as int));

  String _formatPrice(int price) {
    return price.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        );
  }

  String get _customerAddress =>
      widget.user['address'] ?? 'Alamat belum diisi';
  String get _customerName => widget.user['username'] ?? 'Nama User';

  // Cek apakah item dari keranjang (punya id DB) atau dari Beli Sekarang
  bool _isCartItem(Map<String, dynamic> item) {
    final id = item['id'];
    return id != null && id is int;
  }

  // ─────────────────────────────────────────────
  // Update quantity — MINIMUM 1, tidak bisa hapus
  // ─────────────────────────────────────────────
  Future<void> _updateQuantity(int index, int delta) async {
    final item = _items[index];
    final currentQty = item['quantity'] as int;
    final newQty = currentQty + delta;

    // Jika sudah di angka 1 dan mau dikurang → abaikan, tidak terjadi apa-apa
    if (newQty < 1) return;

    // Update state dulu agar UI langsung responsif
    setState(() {
      _items[index] = {...item, 'quantity': newQty};
    });

    // Sync ke DB hanya kalau item berasal dari keranjang
    if (_isCartItem(item)) {
      try {
        await DatabaseHelper.instance
            .updateCartQuantity(item['id'], newQty);
      } catch (e) {
        // Kalau DB gagal, kembalikan state ke semula
        if (mounted) {
          setState(() {
            _items[index] = {...item, 'quantity': currentQty};
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal memperbarui jumlah. Coba lagi.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _buatPesanan() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada item untuk dipesan!')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final orderNumber = DatabaseHelper.instance.generateOrderNumber();
      final orderId = await DatabaseHelper.instance.createOrder({
        'user_id': widget.user['id'],
        'order_number': orderNumber,
        'total_amount': _totalAmount,
        'payment_method': _selectedPayment,
        'payment_status':
            _selectedPayment == 'COD' ? 'Berhasil di Bayar' : 'pending',
        'customer_name': _customerName,
        'customer_address': _customerAddress,
        'created_at': DateTime.now().toIso8601String(),
      });

      for (final item in _items) {
        await DatabaseHelper.instance.insertOrderItem({
          'order_id': orderId,
          'product_id': item['product_id'] ?? item['id'],
          'product_name': item['name'],
          'price': item['price'],
          'quantity': item['quantity'],
        });
      }

      // Clear cart hanya kalau ada item dari keranjang
      if (_items.any(_isCartItem)) {
        await DatabaseHelper.instance.clearCart(widget.user['id']);
      }

      if (!mounted) return;

      if (_selectedPayment == 'QRIS') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QrisPaymentScreen(
              orderId: orderId,
              totalAmount: _totalAmount,
              user: widget.user,
            ),
          ),
        );
      } else {
        final order = await DatabaseHelper.instance.getOrderById(orderId);
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentSuccessScreen(
              order: order!,
              user: widget.user,
            ),
          ),
          (route) => route.isFirst,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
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
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: _teal),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header ──────────────────────
                  Row(
                    children: [
                      Material(
                        color: _teal,
                        borderRadius: BorderRadius.circular(6),
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(6),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(Icons.arrow_back,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Ringkasan Pesanan',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Info Pelanggan ───────────────
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on_outlined,
                            color: _teal, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_customerName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(_customerAddress,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.black87)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Daftar Item ──────────────────
                  ..._items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final qty = item['quantity'] as int;
                    final price = item['price'] as int;
                    final subtotal = price * qty;
                    final isMin = qty <= 1; // sudah di batas minimum

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade100),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Gambar produk
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              item['image_url'] ?? '',
                              width: 70,
                              height: 70,
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, st) => Container(
                                width: 70,
                                height: 70,
                                color: Colors.grey[200],
                                child: const Icon(
                                    Icons.image_not_supported,
                                    color: Colors.grey),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['name'],
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(
                                  'Rp ${_formatPrice(price)} / item',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[500]),
                                ),
                                const SizedBox(height: 8),

                                Row(
                                  children: [
                                    // ── Tombol KURANG ──
                                    // Abu-abu & tidak bisa ditekan saat qty = 1
                                    Material(
                                      color: isMin
                                          ? Colors.grey[300]!
                                          : _teal,
                                      borderRadius:
                                          BorderRadius.circular(4),
                                      child: InkWell(
                                        // onTap null = tidak bisa diklik
                                        onTap: isMin
                                            ? null
                                            : () => _updateQuantity(
                                                index, -1),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                        splashColor: Colors.white30,
                                        child: SizedBox(
                                          width: 30,
                                          height: 30,
                                          child: Icon(
                                            Icons.remove,
                                            // Ikon juga redup saat disabled
                                            color: isMin
                                                ? Colors.grey[400]
                                                : Colors.white,
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // ── Angka quantity ──
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                          milliseconds: 200),
                                      transitionBuilder: (child, anim) =>
                                          ScaleTransition(
                                              scale: anim,
                                              child: child),
                                      child: Container(
                                        key: ValueKey('$index-$qty'),
                                        margin: const EdgeInsets
                                            .symmetric(horizontal: 8),
                                        padding: const EdgeInsets
                                            .symmetric(
                                                horizontal: 14,
                                                vertical: 5),
                                        decoration: BoxDecoration(
                                          color: _teal,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          '$qty',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight:
                                                  FontWeight.bold,
                                              fontSize: 14),
                                        ),
                                      ),
                                    ),

                                    // ── Tombol TAMBAH ──
                                    Material(
                                      color: _teal,
                                      borderRadius:
                                          BorderRadius.circular(4),
                                      child: InkWell(
                                        onTap: () =>
                                            _updateQuantity(index, 1),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                        splashColor: Colors.white30,
                                        child: const SizedBox(
                                          width: 30,
                                          height: 30,
                                          child: Icon(Icons.add,
                                              color: Colors.white,
                                              size: 16),
                                        ),
                                      ),
                                    ),

                                    const Spacer(),

                                    // ── Subtotal ────────
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                          milliseconds: 200),
                                      child: Text(
                                        'Rp ${_formatPrice(subtotal)}',
                                        key: ValueKey(subtotal),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: _teal),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 12),

                  // ── Metode Pembayaran ────────────
                  const Text('Metode Pembayaran',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  _buildPaymentOption(
                      value: 'COD',
                      label: 'Bayar di tempat',
                      prefix: 'COD'),
                  const SizedBox(height: 8),
                  _buildPaymentOption(
                      value: 'QRIS', label: 'QRIS', prefix: 'QRIS'),
                  const SizedBox(height: 16),

                  const Text(
                    'Dengan melakukan pemesanan, Anda menyetujui Syarat dan Ketentuan serta Kebijakan Privasi yang berlaku. Anda menyatakan telah membaca dan memahami seluruh ketentuan tersebut. Transaksi dilakukan melalui platform mitra dengan metode pembayaran yang tersedia.',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom Total ─────────────────────────
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    // ignore: deprecated_member_use
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, -2))
              ],
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total ($_totalQty item)',
                        style: const TextStyle(fontSize: 14)),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        'Rp ${_formatPrice(_totalAmount)}',
                        key: ValueKey(_totalAmount),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: _teal),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        (_isLoading || _items.isEmpty) ? null : _buatPesanan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      disabledBackgroundColor: Colors.grey[300],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            'Buat Pesanan',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text('Di proses oleh Toko Yayang',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption({
    required String value,
    required String label,
    required String prefix,
  }) {
    final isSelected = _selectedPayment == value;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () => setState(() => _selectedPayment = value),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? _teal : Colors.grey[300]!,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4)),
                child: Text(prefix,
                    style: const TextStyle(
                        fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(fontSize: 14)),
              const Spacer(),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: isSelected ? _teal : Colors.grey, width: 2),
                ),
                child: isSelected
                    ? Container(
                        margin: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: _teal),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}