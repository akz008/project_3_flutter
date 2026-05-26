import 'package:flutter/material.dart';
import 'package:project_3/screens/home_screen.dart';

class PaymentSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> order;
  final Map<String, dynamic> user;

  const PaymentSuccessScreen({
    super.key,
    required this.order,
    required this.user,
  });

  static const Color _teal = Color(0xFF1A6B6B);

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final dt = DateTime.parse(dateStr);
      const months = [
        '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
      ];
      return '${dt.day} ${months[dt.month]} ${dt.year}';
    } catch (_) {
      return dateStr;
    }
  }

  String _estimasiTiba(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final dt = DateTime.parse(dateStr);
      const months = [
        '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
      ];
      final start = dt.add(const Duration(days: 1));
      final end = dt.add(const Duration(days: 2));
      return '${start.day}-${end.day} ${months[start.month]} ${start.year}';
    } catch (_) {
      return '-';
    }
  }

  // Konversi kode metode ke label yang tampil di UI
  String _getPaymentMethodLabel(String? method) {
    switch (method?.toUpperCase()) {
      case 'COD':
        return 'COD - Bayar di tempat';
      case 'QRIS':
        return 'QRIS';
      case 'DANA':
        return 'DANA';
      case 'GOPAY':
        return 'GoPay';
      case 'SHOPEEPAY':
        return 'ShopeePay';
      case 'OVO':
        return 'OVO';
      default:
        return method ?? '-';
    }
  }

  // Icon sesuai metode pembayaran
  IconData _getPaymentIcon(String? method) {
    switch (method?.toUpperCase()) {
      case 'COD':
        return Icons.payments_outlined;
      case 'QRIS':
        return Icons.qr_code_2_outlined;
      case 'DANA':
      case 'GOPAY':
      case 'SHOPEEPAY':
      case 'OVO':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.credit_card_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final paymentMethod = order['payment_method']?.toString() ?? '';
    final paymentLabel = _getPaymentMethodLabel(paymentMethod);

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
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: _teal),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 16),

            // ── Header Berhasil ──────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: const Column(
                children: [
                  Text(
                    'PEMBAYARAN BERHASIL',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.green,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Ringkasan Transaksi ──────────────
            _buildSection(
              title: 'RINGKASAN TRANSAKSI',
              content: [
                _buildRow('No. Pesanan:',
                    order['order_number']?.toString() ?? '-'),
                _buildRow(
                    'Tanggal:', _formatDate(order['created_at'])),
                _buildRow('Status:',
                    order['payment_status'] ?? 'Berhasil di Bayar'),
              ],
            ),

            const SizedBox(height: 12),

            // ── Detail Pelanggan ─────────────────
            _buildSection(
              title: 'DETAIL PELANGGAN',
              content: [
                // Nama sejajar
                _buildRow(
                  'Nama:',
                  order['customer_name'] ??
                      user['username'] ??
                      '-',
                ),
                // Alamat sejajar — value langsung di kolom kanan
                // sama seperti Nama, tidak ada indent
                _buildRow(
                  'Alamat:',
                  order['customer_address'] ??
                      user['address'] ??
                      'Alamat belum diisi',
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Metode Pembayaran ────────────────
            // Otomatis tampil sesuai metode yang dipilih
            _buildSection(
              title: 'METODE PEMBAYARAN',
              content: [
                Row(
                  children: [
                    Icon(
                      _getPaymentIcon(paymentMethod),
                      size: 20,
                      color: _teal,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      paymentLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Estimasi Pengiriman ──────────────
            _buildSection(
              title: 'ESTIMASI PENGIRIMAN',
              content: [
                Row(
                  children: [
                    const Icon(Icons.access_time,
                        size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    const Text(
                      'Pesanan diproses: 1-2 hari kerja',
                      style: TextStyle(fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.local_shipping_outlined,
                        size: 16, color: _teal),
                    const SizedBox(width: 6),
                    Text(
                      'Estimasi tiba: ${_estimasiTiba(order['created_at'])}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 24),

            // ── Tombol Beranda ───────────────────
            SizedBox(
              width: 180,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HomeScreen(user: user),
                    ),
                    (route) => false,
                  );
                },
                icon: const Icon(Icons.arrow_back),
                label: const Text('BERANDA'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 8),

            // Customer Service
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.phone, size: 14, color: Colors.grey),
                SizedBox(width: 4),
                Text(
                  'Customer Service: 0838-3729-6183',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Terima kasih telah berbelanja di TOKO YAYANG!',
              style: TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> content,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8)),
            ),
            child: Text(
              title,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: content,
            ),
          ),
        ],
      ),
    );
  }

  // Row dengan label kiri (lebar tetap) dan value kanan — sejajar
  Widget _buildRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight:
                    bold ? FontWeight.bold : FontWeight.normal,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight:
                    bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}