import 'dart:math';
import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
//  Model pesan
// ─────────────────────────────────────────────
class ChatMessage {
  final String role; // 'user' | 'bot' | 'owner'
  final String? text;
  final List<ProductInfo>? products;
  const ChatMessage({required this.role, this.text, this.products});
}

// ─────────────────────────────────────────────
//  Model produk
// ─────────────────────────────────────────────
class ProductInfo {
  final String name;
  final String price;
  final String stock;
  final IconData icon;
  const ProductInfo({
    required this.name,
    required this.price,
    required this.stock,
    this.icon = Icons.inventory_2_outlined,
  });
}

// ─────────────────────────────────────────────
//  Screen utama
// ─────────────────────────────────────────────
class ChatbotScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const ChatbotScreen({super.key, required this.user});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  static const Color _teal = Color(0xFF1A6B6B);
  static const Color _tealLight = Color(0xFFE1F5EE);
  static const Color _ownerAmber = Color(0xFFFAEEDA);
  static const Color _ownerAmberDark = Color(0xFF854F0B);
  static const Color _userBubble = Color(0xFF0F6E56);

  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  // ✅ Status owner: ditentukan otomatis saat init (simulasi)
  late bool _isOwnerActive;
  int _ownerReplyIdx = 0;

  // ── Balasan simulasi owner ────────────────────
  final List<String> _ownerReplies = [
    'Halo kak! Ini owner langsung ya 😊 Ada yang bisa dibantu?',
    'Barangnya ada stok kak, mau diproses sekarang?',
    'Iya kak tersedia! Mau kirim ke mana? Bisa COD juga lho 🙏',
    'Siap kak! Nanti kami bantu proses pesanannya ya. Terima kasih sudah belanja di sini 🛍️',
    'Untuk info lebih lanjut silakan hubungi kami di 0836-3729-6183 ya kak 😊',
  ];

  @override
  void initState() {
    super.initState();

    // ✅ Simulasi otomatis: acak apakah owner aktif atau sibuk
    _isOwnerActive = Random().nextBool();

    // Pesan sambutan sesuai status owner
    if (_isOwnerActive) {
      _messages.add(const ChatMessage(
        role: 'owner',
        text: '👋 Halo! Selamat datang di Toko Yayang.\nOwner sedang aktif dan siap melayani Anda!',
      ));
    } else {
      _messages.add(const ChatMessage(
        role: 'bot',
        text: '👋 Halo! Selamat datang di Toko Yayang.\nOwner sedang sibuk, bot kami siap membantu Anda 🤖',
      ));
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(role: 'user', text: text));
      _isTyping = true;
    });
    _msgCtrl.clear();
    _scrollToBottom();

    // ✅ Delay realistis: owner lebih lambat (manusia), bot lebih cepat
    final delay = _isOwnerActive
        ? Duration(milliseconds: 1500 + Random().nextInt(1000))
        : const Duration(milliseconds: 900);

    await Future.delayed(delay);

    if (!mounted) return;

    if (_isOwnerActive) {
      // ✅ Owner aktif: balas simulasi seperti manusia
      final reply = _ownerReplies[_ownerReplyIdx % _ownerReplies.length];
      _ownerReplyIdx++;
      setState(() {
        _messages.add(ChatMessage(role: 'owner', text: reply));
        _isTyping = false;
      });
    } else {
      // ✅ Owner sibuk: bot balas otomatis
      final lower = text.toLowerCase();
      final List<ProductInfo> found = _searchProducts(lower);

      setState(() {
        if (found.isNotEmpty) {
          _messages.add(ChatMessage(
            role: 'bot',
            text: 'Berikut hasil pencarian untuk "$text":',
            products: found,
          ));
        } else {
          _messages.add(_getFallbackMessage(lower));
        }
        _isTyping = false;
      });
    }

    _scrollToBottom();
  }

  List<ProductInfo> _searchProducts(String query) {
    final db = <String, List<ProductInfo>>{
      'bata|hebel|beton': [
        const ProductInfo(
          name: 'Bata Merah',
          price: 'Rp 1.500/buah',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.home_work_outlined,
        ),
        const ProductInfo(
          name: 'Bata Hebel',
          price: 'Rp 7.000/buah',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.home_work_outlined,
        ),
      ],
      'semen|pasir|material': [
        const ProductInfo(
          name: 'Semen 1 Kg',
          price: 'Rp 4.000/kg',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.construction_outlined,
        ),
        const ProductInfo(
          name: 'Pasir 10 Kg',
          price: 'Rp 10.000/10kg',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.construction_outlined,
        ),
      ],
      'paku': [
        const ProductInfo(
          name: 'Paku Kayu',
          price: 'Rp 5.000/ons',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.hardware_outlined,
        ),
        const ProductInfo(
          name: 'Paku Beton',
          price: 'Rp 7.000/ons',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.hardware_outlined,
        ),
        const ProductInfo(
          name: 'Paku Rivet',
          price: 'Rp 15.000/pak',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.hardware_outlined,
        ),
      ],
      'plastik|mangkok|piring|gelas|gayung|peralatan|dapur': [
        const ProductInfo(
          name: 'Mangkok Plastik',
          price: 'Rp 5.000/pcs',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.restaurant_outlined,
        ),
        const ProductInfo(
          name: 'Piring Plastik',
          price: 'Rp 5.000/pcs',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.restaurant_outlined,
        ),
        const ProductInfo(
          name: 'Gelas Plastik',
          price: 'Rp 5.000/pcs',
          stock: 'Stok: Tersedia ✓',
          icon: Icons.local_cafe_outlined,
        ),
      ],
    };

    for (final entry in db.entries) {
      final keys = entry.key.split('|');
      if (keys.any((k) => query.contains(k))) {
        return entry.value;
      }
    }
    return [];
  }

  ChatMessage _getFallbackMessage(String query) {
    if (query.contains('harga') || query.contains('price')) {
      return const ChatMessage(
        role: 'bot',
        text: 'Harga produk kami sangat terjangkau! Bata Merah mulai Rp 1.500/buah, Semen 1 Kg Rp 4.000, dll. Silakan cek halaman produk untuk info lengkap.',
      );
    } else if (query.contains('pengiriman') || query.contains('kirim')) {
      return const ChatMessage(
        role: 'bot',
        text: 'Estimasi pengiriman 1–2 hari kerja. Kami melayani pengiriman ke seluruh wilayah Bandung dan sekitarnya 🚚',
      );
    } else if (query.contains('bayar') || query.contains('pembayaran') || query.contains('qris')) {
      return const ChatMessage(
        role: 'bot',
        text: 'Kami menerima COD (Bayar di tempat) dan QRIS (Dana, GoPay, ShopeePay, OVO). Pilih yang paling nyaman untuk Anda 💳',
      );
    }
    return const ChatMessage(
      role: 'bot',
      text: 'Maaf, saya tidak menemukan produk yang dimaksud 😔\nSilakan hubungi CS kami di 0836-3729-6183 atau coba kata kunci lain ya!',
    );
  }

  // ══════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildMessageList()),
          _buildInputBar(),
        ],
      ),
    );
  }

  // ── Header — status otomatis, tanpa toggle ────
  Widget _buildHeader() {
    return SafeArea(
      bottom: false,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back, size: 22),
            ),
            const SizedBox(width: 10),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _tealLight,
                shape: BoxShape.circle,
                border: Border.all(color: _teal, width: 1.5),
              ),
              child: const Center(
                child: Text(
                  'CS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _teal,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Customer Service',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 6),
                      // ✅ Indikator warna otomatis sesuai status
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _isOwnerActive
                              ? const Color(0xFF27500A)
                              : const Color(0xFFBA7517),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  // ✅ Status teks otomatis
                  Text(
                    _isOwnerActive ? '● Owner Aktif' : '● Owner Sibuk – Bot Aktif',
                    style: TextStyle(
                      fontSize: 11,
                      color: _isOwnerActive
                          ? const Color(0xFF27500A)
                          : const Color(0xFFBA7517),
                    ),
                  ),
                ],
              ),
            ),
            // ✅ Badge otomatis sesuai status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _isOwnerActive ? _ownerAmber : _tealLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _isOwnerActive ? 'Owner Online' : 'Bot Aktif',
                style: TextStyle(
                  fontSize: 10,
                  color: _isOwnerActive ? _ownerAmberDark : _teal,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageList() {
    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: _messages.length + (_isTyping ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == _messages.length && _isTyping) {
          return _buildTypingIndicator();
        }
        final msg = _messages[i];
        if (i == 0) {
          return Column(
            children: [
              _buildDateDivider(),
              _buildMessageBubble(msg),
            ],
          );
        }
        return _buildMessageBubble(msg);
      },
    );
  }

  Widget _buildDateDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Center(
        child: Text(
          'Hari ini',
          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final isUser = msg.role == 'user';
    final isOwner = msg.role == 'owner';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!isUser)
            Padding(
              padding: const EdgeInsets.only(left: 40, bottom: 3),
              child: _buildRoleBadge(isOwner),
            ),
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser) ...[
                _buildAvatar(isOwner),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (msg.text != null)
                      _buildTextBubble(msg.text!, isUser, isOwner),
                    if (msg.products != null && msg.products!.isNotEmpty)
                      ...msg.products!.map((p) => _buildProductCard(p)),
                  ],
                ),
              ),
              if (isUser) const SizedBox(width: 8),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(bool isOwner) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isOwner ? _ownerAmber : _tealLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isOwner ? '👤 Owner' : '🤖 Bot CS',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: isOwner ? _ownerAmberDark : _teal,
        ),
      ),
    );
  }

  Widget _buildAvatar(bool isOwner) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isOwner ? _ownerAmber : _tealLight,
        shape: BoxShape.circle,
        border: Border.all(
          color: isOwner ? _ownerAmberDark : _teal,
          width: 1.2,
        ),
      ),
      child: Icon(
        isOwner ? Icons.person_outline : Icons.smart_toy_outlined,
        size: 16,
        color: isOwner ? _ownerAmberDark : _teal,
      ),
    );
  }

  Widget _buildTextBubble(String text, bool isUser, bool isOwner) {
    Color bg;
    Color textColor;
    BorderRadius radius;

    if (isUser) {
      bg = _userBubble;
      textColor = Colors.white;
      radius = const BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(16),
        bottomLeft: Radius.circular(16),
        bottomRight: Radius.circular(0),
      );
    } else {
      bg = Colors.white;
      textColor = Colors.black87;
      radius = const BorderRadius.only(
        topLeft: Radius.circular(0),
        topRight: Radius.circular(16),
        bottomLeft: Radius.circular(16),
        bottomRight: Radius.circular(16),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: isUser
            ? null
            : Border.all(
                color: isOwner
                    ? _ownerAmberDark.withValues(alpha: 0.3)
                    : _teal.withValues(alpha: 0.25),
                width: 0.8,
              ),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 13, height: 1.45, color: textColor),
      ),
    );
  }

  Widget _buildProductCard(ProductInfo p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _tealLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(p.icon, color: _teal, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(p.price,
                    style: const TextStyle(
                        fontSize: 12, color: _teal, fontWeight: FontWeight.w500)),
                Text(p.stock,
                    style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _isOwnerActive ? _ownerAmber : _tealLight,
              shape: BoxShape.circle,
              border: Border.all(
                color: _isOwnerActive ? _ownerAmberDark : _teal,
                width: 1.2,
              ),
            ),
            child: Icon(
              _isOwnerActive ? Icons.person_outline : Icons.smart_toy_outlined,
              size: 16,
              color: _isOwnerActive ? _ownerAmberDark : _teal,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _teal.withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DotIndicator(delay: 0),
                SizedBox(width: 4),
                _DotIndicator(delay: 200),
                SizedBox(width: 4),
                _DotIndicator(delay: 400),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _msgCtrl,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Ketik pesan...',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: _teal,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Animasi titik typing
// ─────────────────────────────────────────────
class _DotIndicator extends StatefulWidget {
  final int delay;
  const _DotIndicator({required this.delay});

  @override
  State<_DotIndicator> createState() => _DotIndicatorState();
}

class _DotIndicatorState extends State<_DotIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _anim = Tween<double>(begin: 0.25, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: const CircleAvatar(
        radius: 4,
        backgroundColor: Color(0xFF1A6B6B),
      ),
    );
  }
}