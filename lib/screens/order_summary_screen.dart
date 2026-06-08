import 'dart:io';
import 'package:flutter/material.dart';
import 'package:project_3/services/api_service.dart';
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

  // ── Voucher ──
  final _voucherController = TextEditingController();
  bool _isValidatingVoucher = false;
  int? _voucherId;
  int _discountAmount = 0; // nominal rupiah
  String? _voucherMessage;
  bool _voucherValid = false;

  @override
  void initState() {
    super.initState();
    _items = widget.cartItems
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  @override
  void dispose() {
    _voucherController.dispose();
    super.dispose();
  }

  int get _subtotal => _items.fold(
        0,
        (sum, item) =>
            sum + (item['price'] as int) * (item['quantity'] as int),
      );

  int get _totalAmount => (_subtotal - _discountAmount).clamp(0, _subtotal);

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

  bool _isCartItem(Map<String, dynamic> item) {
    final id = item['id'];
    return id != null && id is int;
  }

  Widget _buildItemImage(String imageUrl) {
    const double size = 70;
    final placeholder = Container(
      width: size, height: size,
      color: Colors.grey[200],
      child: const Icon(Icons.image_not_supported, color: Colors.grey),
    );
    if (imageUrl.isEmpty) return placeholder;
    if (imageUrl.startsWith('assets/')) {
      return Image.asset(imageUrl, width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder);
    }
    if (imageUrl.startsWith('http')) {
      return Image.network(imageUrl, width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder);
    }
    return Image.file(File(imageUrl), width: size, height: size, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder);
  }

  Future<void> _updateQuantity(int index, int delta) async {
    final item = _items[index];
    final currentQty = item['quantity'] as int;
    final newQty = currentQty + delta;
    if (newQty < 1) return;
    setState(() { _items[index] = {...item, 'quantity': newQty}; });
    if (_isCartItem(item)) {
      try {
        await ApiService.updateCartQuantity(item['id'], newQty);
      } catch (e) {
        if (mounted) {
          setState(() { _items[index] = {...item, 'quantity': currentQty}; });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal memperbarui jumlah.'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  // ── Validasi Voucher ──
  Future<void> _validateVoucher() async {
    final code = _voucherController.text.trim().toUpperCase();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan kode voucher terlebih dahulu!')),
      );
      return;
    }

    setState(() {
      _isValidatingVoucher = true;
      _voucherMessage = null;
      _voucherValid = false;
      _discountAmount = 0;
      _voucherId = null;
    });

    try {
      final result = await ApiService.validateVoucher(code);

      if (result['valid'] == true) {
        final discount = result['discount'];
        final discountNominal = discount is int
            ? discount
            : int.tryParse(discount.toString()) ?? 0;

        final minPurchase = result['min_purchase'];
        final minNominal = minPurchase is int
            ? minPurchase
            : int.tryParse(minPurchase.toString()) ?? 0;

        // Cek minimum pembelian di Flutter
        if (_subtotal < minNominal) {
          setState(() {
            _voucherMessage =
                '❌ Minimum pembelian Rp ${_formatPrice(minNominal)} untuk memakai voucher ini';
            _voucherValid = false;
            _discountAmount = 0;
          });
          return;
        }

        setState(() {
          _voucherId = result['voucher_id'];
          _discountAmount = discountNominal;
          _voucherValid = true;
          _voucherMessage =
              '✅ Voucher valid! Hemat Rp ${_formatPrice(discountNominal)}';
        });
      } else {
        setState(() {
          _voucherMessage = '❌ ${result['message'] ?? 'Voucher tidak valid'}';
          _voucherValid = false;
          _discountAmount = 0;
          _voucherId = null;
        });
      }
    } catch (e) {
      setState(() {
        _voucherMessage = '❌ Gagal memvalidasi voucher. Cek koneksi!';
        _voucherValid = false;
      });
    } finally {
      setState(() => _isValidatingVoucher = false);
    }
  }

  Future<void> _buatPesanan() async {
    if (_items.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final orderItems = _items.map((item) => {
        'product_id': item['product_id'] ?? item['id'],
        'name':       item['name'],
        'price':      item['price'],
        'quantity':   item['quantity'],
      }).toList();

      final response = await ApiService.createOrder(
        totalAmount:     _totalAmount,
        paymentMethod:   _selectedPayment,
        customerName:    _customerName,
        customerAddress: _customerAddress,
        items:           orderItems,
      );

      final orderId = response['order']['id'] as int;

      if (_voucherValid && _voucherId != null) {
        await ApiService.useVoucher(_voucherId!);
      }
      if (_items.any(_isCartItem)) {
        await ApiService.clearCart();
      }
      if (!mounted) return;

      if (_selectedPayment == 'QRIS') {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => QrisPaymentScreen(
            orderId: orderId, totalAmount: _totalAmount, user: widget.user),
        ));
      } else {
        final order = await ApiService.getOrderById(orderId);
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
          builder: (_) => PaymentSuccessScreen(order: order, user: widget.user),
        ), (route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat pesanan: $e'), backgroundColor: Colors.red),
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
        title: const Text('TOKO YAYANG',
            style: TextStyle(color: Color(0xFF1A6B6B), fontWeight: FontWeight.bold, fontSize: 20, letterSpacing: 1.5)),
        actions: [
          IconButton(icon: const Icon(Icons.shopping_cart_outlined, color: _teal), onPressed: () {}),
          IconButton(icon: const Icon(Icons.person_outline, color: _teal), onPressed: () {}),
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
                  // Header
                  Row(children: [
                    Material(
                      color: _teal,
                      borderRadius: BorderRadius.circular(6),
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(6),
                        child: const Padding(padding: EdgeInsets.all(6),
                            child: Icon(Icons.arrow_back, color: Colors.white, size: 18)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Ringkasan Pesanan',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 16),

                  // Info Pelanggan
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.location_on_outlined, color: _teal, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(_customerAddress, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // Daftar Item
                  ..._items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final qty = item['quantity'] as int;
                    final price = item['price'] as int;
                    final subtotal = price * qty;
                    final isMin = qty <= 1;
                    final imageUrl = (item['image_url'] ?? '').toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade100),
                      ),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        ClipRRect(borderRadius: BorderRadius.circular(6),
                            child: _buildItemImage(imageUrl)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text('Rp ${_formatPrice(price)} / item',
                              style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                          const SizedBox(height: 8),
                          Row(children: [
                            Material(
                              color: isMin ? Colors.grey[300]! : _teal,
                              borderRadius: BorderRadius.circular(4),
                              child: InkWell(
                                onTap: isMin ? null : () => _updateQuantity(index, -1),
                                borderRadius: BorderRadius.circular(4),
                                child: SizedBox(width: 30, height: 30,
                                    child: Icon(Icons.remove,
                                        color: isMin ? Colors.grey[400] : Colors.white, size: 16)),
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                              decoration: BoxDecoration(color: _teal, borderRadius: BorderRadius.circular(4)),
                              child: Text('$qty', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            ),
                            Material(
                              color: _teal,
                              borderRadius: BorderRadius.circular(4),
                              child: InkWell(
                                onTap: () => _updateQuantity(index, 1),
                                borderRadius: BorderRadius.circular(4),
                                child: const SizedBox(width: 30, height: 30,
                                    child: Icon(Icons.add, color: Colors.white, size: 16)),
                              ),
                            ),
                            const Spacer(),
                            Text('Rp ${_formatPrice(subtotal)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _teal)),
                          ]),
                        ])),
                      ]),
                    );
                  }),

                  const SizedBox(height: 12),

                  // Input Voucher
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Kode Voucher',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            controller: _voucherController,
                            textCapitalization: TextCapitalization.characters,
                            enabled: !_voucherValid,
                            decoration: InputDecoration(
                              hintText: 'Contoh: DISKON10',
                              hintStyle: const TextStyle(fontSize: 13),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              isDense: true,
                              suffixIcon: _voucherValid
                                  ? const Icon(Icons.check_circle, color: Colors.teal, size: 20)
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _isValidatingVoucher || _voucherValid ? null : _validateVoucher,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _voucherValid ? Colors.grey : _teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                          child: _isValidatingVoucher
                              ? const SizedBox(width: 16, height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : Text(_voucherValid ? 'Terpakai' : 'Pakai'),
                        ),
                      ]),
                      if (_voucherMessage != null) ...[
                        const SizedBox(height: 6),
                        Text(_voucherMessage!,
                            style: TextStyle(fontSize: 12,
                                color: _voucherValid ? Colors.teal : Colors.red)),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // Metode Pembayaran
                  const Text('Metode Pembayaran',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  _buildPaymentOption(value: 'COD', label: 'Bayar di tempat', prefix: 'COD'),
                  const SizedBox(height: 8),
                  _buildPaymentOption(value: 'QRIS', label: 'QRIS', prefix: 'QRIS'),
                  const SizedBox(height: 16),
                  const Text(
                    'Dengan melakukan pemesanan, Anda menyetujui Syarat dan Ketentuan serta Kebijakan Privasi yang berlaku.',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Total
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(
                  // ignore: deprecated_member_use
                  color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, -2))],
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Subtotal ($_totalQty item)',
                    style: const TextStyle(fontSize: 13, color: Colors.grey)),
                Text('Rp ${_formatPrice(_subtotal)}', style: const TextStyle(fontSize: 13)),
              ]),
              if (_discountAmount > 0) ...[
                const SizedBox(height: 4),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Diskon Voucher',
                      style: TextStyle(fontSize: 13, color: Colors.teal)),
                  Text('- Rp ${_formatPrice(_discountAmount)}',
                      style: const TextStyle(fontSize: 13, color: Colors.teal)),
                ]),
              ],
              const SizedBox(height: 6),
              const Divider(height: 1),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                Text('Rp ${_formatPrice(_totalAmount)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _teal)),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_isLoading || _items.isEmpty) ? null : _buatPesanan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    disabledBackgroundColor: Colors.grey[300],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Buat Pesanan',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 4),
              const Text('Di proses oleh Toko Yayang',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption({required String value, required String label, required String prefix}) {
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
            border: Border.all(color: isSelected ? _teal : Colors.grey[300]!, width: isSelected ? 2 : 1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(4)),
              child: Text(prefix, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(fontSize: 14)),
            const Spacer(),
            Container(
              width: 20, height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? _teal : Colors.grey, width: 2),
              ),
              child: isSelected
                  ? Container(margin: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: _teal))
                  : null,
            ),
          ]),
        ),
      ),
    );
  }
}