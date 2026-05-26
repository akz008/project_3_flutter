import 'package:flutter/material.dart';
import 'package:project_3/services/api_service.dart';
import 'package:project_3/screens/order_summary_screen.dart';

class CartScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const CartScreen({super.key, required this.user});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const Color _teal = Color(0xFF1A6B6B);
  List<Map<String, dynamic>> _cartItems = [];
  bool _selectAll = false;

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  Future<void> _loadCart() async {
    try {
      // ✅ SESUDAH — pakai API (tidak perlu kirim user_id, diambil dari token)
      final items = await ApiService.getCart();
      setState(() {
        _cartItems =
            items.map((item) => Map<String, dynamic>.from(item)).toList();
        _selectAll = _cartItems.isNotEmpty &&
            _cartItems.every((i) => i['selected'] == 1);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Gagal memuat keranjang. Periksa koneksi!'),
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

  int get _totalPrice {
    return _cartItems
        .where((item) => item['selected'] == 1)
        .fold(
            0,
            (sum, item) =>
                sum + (item['price'] as int) * (item['quantity'] as int));
  }

  int get _selectedCount =>
      _cartItems.where((item) => item['selected'] == 1).length;

  Future<void> _updateQuantity(int index, int delta) async {
    final item = _cartItems[index];
    final currentQty = item['quantity'] as int;
    final newQty = currentQty + delta;

    if (newQty < 1) return;

    setState(() {
      _cartItems[index] = {...item, 'quantity': newQty};
    });

    try {
      // ✅ SESUDAH — pakai API
      await ApiService.updateCartQuantity(item['id'], newQty);
    } catch (e) {
      if (mounted) {
        setState(() {
          _cartItems[index] = {...item, 'quantity': currentQty};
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

  Future<void> _toggleSelect(int index) async {
    final item = _cartItems[index];
    final newSelected = item['selected'] == 1 ? 0 : 1;

    // ✅ SESUDAH — pakai API
    await ApiService.updateCartSelected(item['id'], newSelected);
    setState(() {
      _cartItems[index] = {...item, 'selected': newSelected};
      _selectAll = _cartItems.every((i) => i['selected'] == 1);
    });
  }

  Future<void> _toggleSelectAll(bool? value) async {
    final newVal = value == true ? 1 : 0;

  
    for (final item in _cartItems) {
      await ApiService.updateCartSelected(item['id'], newVal);
    }
    setState(() {
      _selectAll = value ?? false;
      _cartItems =
          _cartItems.map((item) => {...item, 'selected': newVal}).toList();
    });
  }

  void _buatPesanan() {
    final selectedItems =
        _cartItems.where((i) => i['selected'] == 1).toList();
    if (selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih produk terlebih dahulu!')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderSummaryScreen(
          user: widget.user,
          cartItems: selectedItems,
          totalAmount: _totalPrice,
        ),
      ),
    ).then((_) => _loadCart());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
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
          // ── Header ──────────────────────────────
          Container(
            color: Colors.white,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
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
                  'Keranjang',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          // ── Daftar Item ──────────────────────────
          Expanded(
            child: _cartItems.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_cart_outlined,
                            size: 64, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('Keranjang kosong',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _cartItems.length,
                    itemBuilder: (context, index) {
                      return _buildCartItem(_cartItems[index], index);
                    },
                  ),
          ),

          // ── Bottom Bar ───────────────────────────
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  // ignore: deprecated_member_use
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                )
              ],
            ),
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 14),
            child: Row(
              children: [
                Checkbox(
                  value: _selectAll,
                  onChanged: _cartItems.isEmpty ? null : _toggleSelectAll,
                  activeColor: _teal,
                ),
                const Text('Semua', style: TextStyle(fontSize: 14)),
                const Spacer(),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    _formatPrice(_totalPrice),
                    key: ValueKey(_totalPrice),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _teal,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _selectedCount == 0 ? null : _buatPesanan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _teal,
                    disabledBackgroundColor: Colors.grey[300],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    elevation: 0,
                  ),
                  child: Text(
                    _selectedCount > 0
                        ? 'Buat Pesanan ($_selectedCount)'
                        : 'Buat Pesanan',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(Map<String, dynamic> item, int index) {
    final qty = item['quantity'] as int;
    final price = item['price'] as int;
    final subtotal = price * qty;
    final isMin = qty <= 1;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Checkbox(
            value: item['selected'] == 1,
            onChanged: (_) => _toggleSelect(index),
            activeColor: _teal,
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              item['image_url'] ?? '',
              width: 70,
              height: 70,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 70,
                height: 70,
                color: Colors.grey[200],
                child: const Icon(Icons.image_not_supported,
                    color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'],
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_formatPrice(price)} / item',
                  style:
                      TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Material(
                      color: isMin ? Colors.grey[300]! : _teal,
                      borderRadius: BorderRadius.circular(4),
                      child: InkWell(
                        onTap: isMin
                            ? null
                            : () => _updateQuantity(index, -1),
                        borderRadius: BorderRadius.circular(4),
                        splashColor: Colors.white30,
                        child: SizedBox(
                          width: 30,
                          height: 30,
                          child: Icon(
                            Icons.remove,
                            color: isMin
                                ? Colors.grey[400]
                                : Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Container(
                        key: ValueKey('$index-$qty'),
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: _teal,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '$qty',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14),
                        ),
                      ),
                    ),
                    Material(
                      color: _teal,
                      borderRadius: BorderRadius.circular(4),
                      child: InkWell(
                        onTap: () => _updateQuantity(index, 1),
                        borderRadius: BorderRadius.circular(4),
                        splashColor: Colors.white30,
                        child: const SizedBox(
                          width: 30,
                          height: 30,
                          child: Icon(Icons.add,
                              color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                    const Spacer(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        _formatPrice(subtotal),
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
  }
}