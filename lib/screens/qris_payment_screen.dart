import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:project_3/database/database_helper.dart';
import 'package:project_3/screens/payment_success_screen.dart';

class QrisPaymentScreen extends StatefulWidget {
  final int orderId;
  final int totalAmount;
  final Map<String, dynamic> user;

  const QrisPaymentScreen({
    super.key,
    required this.orderId,
    required this.totalAmount,
    required this.user,
  });

  @override
  State<QrisPaymentScreen> createState() => _QrisPaymentScreenState();
}

class _QrisPaymentScreenState extends State<QrisPaymentScreen> {
  static const Color _teal = Color(0xFF1A6B6B);
  String? _selectedMethod; // metode yang dipilih user

  String _formatPrice(int price) {
    return price.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        );
  }

  Future<void> _cancelOrder() async {
    await DatabaseHelper.instance
        .updateOrderStatus(widget.orderId, 'dibatalkan');
    if (mounted) Navigator.pop(context);
  }

  void _selectPaymentMethod(String method) {
    setState(() => _selectedMethod = method);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        title: Text('Konfirmasi Pembayaran via $method'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total: Rp ${_formatPrice(widget.totalAmount)}'),
            const SizedBox(height: 8),
            Text('Metode: $method'),
            const SizedBox(height: 12),
            const Text(
              'Pastikan Anda telah scan QR code di atas dan pembayaran berhasil.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal',
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // Kirim method yang dipilih ke _confirmPayment
              await _confirmPayment(method);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Simpan method yang dipilih ke DB, lalu ke PaymentSuccessScreen
  // ─────────────────────────────────────────────
  Future<void> _confirmPayment(String method) async {
    final db = DatabaseHelper.instance;

    // Update status pembayaran
    await db.updateOrderStatus(widget.orderId, 'Berhasil di Bayar');

    // Update payment_method di DB sesuai metode yang dipilih
    // (DANA / GoPay / ShopeePay / OVO)
    final database = await db.database;
    await database.update(
      'orders',
      {'payment_method': method},
      where: 'id = ?',
      whereArgs: [widget.orderId],
    );

    // Ambil data order terbaru (sudah include method baru)
    final order = await db.getOrderById(widget.orderId);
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

  @override
  Widget build(BuildContext context) {
    final qrData =
        'TOKO_YAYANG_ORDER_${widget.orderId}_${widget.totalAmount}';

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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 8),
              const Text(
                'PEMBAYARAN QRIS',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 20),

              // ── QR Code ───────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  children: [
                    QrImageView(
                      data: qrData,
                      version: QrVersions.auto,
                      size: 200,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Scan QR code untuk membayar',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'QRIS',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Total & Pilih Metode ──────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Total
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Pembayaran',
                            style:
                                TextStyle(fontWeight: FontWeight.w500)),
                        Text(
                          _formatPrice(widget.totalAmount),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Tombol pilih e-wallet
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildAppBtn('DANA', const Color(0xFF108EE9),
                            onTap: () =>
                                _selectPaymentMethod('DANA')),
                        const SizedBox(width: 8),
                        _buildAppBtn('GoPay', const Color(0xFF00AA13),
                            onTap: () =>
                                _selectPaymentMethod('GoPay')),
                        const SizedBox(width: 8),
                        _buildAppBtn(
                            'ShopeePay', const Color(0xFFEE4D2D),
                            onTap: () =>
                                _selectPaymentMethod('ShopeePay')),
                        const SizedBox(width: 8),
                        _buildAppBtn('OVO', const Color(0xFF4C2C86),
                            onTap: () =>
                                _selectPaymentMethod('OVO')),
                      ],
                    ),

                    // Indikator metode yang dipilih
                    if (_selectedMethod != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          // ignore: deprecated_member_use
                          color: _teal.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _teal),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                                Icons.check_circle_outline,
                                color: _teal,
                                size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Dipilih: $_selectedMethod',
                              style: const TextStyle(
                                color: _teal,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Instruksi
                    ...const [
                      '• Buka aplikasi dompet digital / m-banking Anda',
                      '• Pilih menu QRIS / QR scanner di aplikasi Anda',
                      '• Scan QR code yang ditampilkan untuk membayar',
                    ].map(
                      (text) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(text,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Center(
                      child: TextButton(
                        onPressed: _cancelOrder,
                        child: const Text(
                          'Batalkan Pesanan',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('KEMBALI'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBtn(String name, Color color,
      {required VoidCallback onTap}) {
    final isSelected = _selectedMethod == name;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    // ignore: deprecated_member_use
                    color: color.withOpacity(0.5),
                    blurRadius: 8,
                    spreadRadius: 1,
                  )
                ]
              : [],
          border: isSelected
              ? Border.all(color: Colors.white, width: 2)
              : null,
        ),
        child: Text(
          name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}