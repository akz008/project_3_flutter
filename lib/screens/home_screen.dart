import 'dart:io';
import 'package:flutter/material.dart';
import 'package:project_3/database/database_helper.dart';
import 'package:project_3/screens/product_detail_screen.dart';
import 'package:project_3/screens/cart_screen.dart';
import 'package:project_3/screens/profile_screen.dart';
import 'package:project_3/screens/chatbot_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const Color _teal = Color(0xFF1A6B6B);
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _filtered = [];
  String _selectedCategory = 'Semua';
  final _searchController = TextEditingController();
  bool _isLoading = true;
  late Map<String, dynamic> _currentUser;
  final List<String> _categories = [
    'Semua',
    'Bahan Bangunan',
    'Alat Rumah Tangga'
  ];

  // ── Animasi pulse untuk tombol AI ────────────
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _currentUser = Map<String, dynamic>.from(widget.user);
    _loadProducts();

    // Animasi pulse — mengembang dan mengecil terus-menerus
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final products = await DatabaseHelper.instance.getAllProducts();
      setState(() {
        _products = products;
        _filtered = products;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat produk: $e')),
        );
      }
    }
  }

  Future<void> _reloadUser() async {
    final updatedUser = await DatabaseHelper.instance
        .getUserByUsername(_currentUser['username']);
    if (updatedUser != null && mounted) {
      setState(() => _currentUser = updatedUser);
    }
  }

  void _filterProducts(String category) {
    setState(() {
      _selectedCategory = category;
      _filtered = category == 'Semua'
          ? _products
          : _products.where((p) => p['category'] == category).toList();
    });
  }

  void _search(String keyword) {
    setState(() {
      if (keyword.isEmpty) {
        _filtered = _selectedCategory == 'Semua'
            ? _products
            : _products
                .where((p) => p['category'] == _selectedCategory)
                .toList();
      } else {
        _filtered = _products
            .where((p) => (p['name'] as String)
                .toLowerCase()
                .contains(keyword.toLowerCase()))
            .toList();
      }
    });
  }

  String _formatPrice(int price) {
    return 'Rp.${price.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        )}';
  }

  // ── Widget tombol AI yang menarik ─────────────
  Widget _buildAiButton() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatbotScreen(user: _currentUser),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Lingkaran pulse di belakang
            ScaleTransition(
              scale: _pulseAnim,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.25),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // Tombol utama
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A6B6B), Color(0xFF25A09A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _teal.withOpacity(0.45),
                    blurRadius: 8,
                    spreadRadius: 1,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.smart_toy_rounded,
                      color: Colors.white, size: 14),
                  Text(
                    'AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 8,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),

            // Badge titik hijau muda (online indicator)
            Positioned(
              right: 1,
              top: 1,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: const Color(0xFF69F0AE),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
          // ── Tombol AI baru ──
          _buildAiButton(),

          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined, color: _teal),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CartScreen(user: _currentUser),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: _teal),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(user: _currentUser),
                ),
              );
              await _reloadUser();
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _search,
              decoration: InputDecoration(
                hintText: 'Cari...',
                prefixIcon:
                    const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),

          // Tagline
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Kualitas terbaik untuk kebutuhan rumah\ntangga dan pembangunan Anda.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // Category Filter
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((cat) {
                  final isSelected = cat == _selectedCategory;
                  return GestureDetector(
                    onTap: () => _filterProducts(cat),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color:
                            isSelected ? _teal : Colors.grey[300],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : Colors.black87,
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Product Grid
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada produk tersedia.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadProducts,
                        child: GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.85,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: _filtered.length,
                          itemBuilder: (context, index) {
                            final product = _filtered[index];
                            return GestureDetector(
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ProductDetailScreen(
                                      productId: product['id'],
                                      user: _currentUser,
                                    ),
                                  ),
                                );
                              },
                              child: _buildProductCard(product),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductImage(String imageUrl) {
    if (imageUrl.isEmpty) {
      return Container(color: Colors.grey[200],
          child: const Icon(Icons.image_not_supported, color: Colors.grey));
    }
    if (imageUrl.startsWith('assets/')) {
      return Image.asset(imageUrl, width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: Colors.grey[200],
              child: const Icon(Icons.image_not_supported, color: Colors.grey)));
    }
    if (!imageUrl.startsWith('http')) {
      return Image.file(File(imageUrl), width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: Colors.grey[200],
              child: const Icon(Icons.image_not_supported, color: Colors.grey)));
    }
    return Image.network(imageUrl, width: double.infinity, fit: BoxFit.cover,
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return Container(color: Colors.grey[200],
              child: const Center(child: CircularProgressIndicator(strokeWidth: 2)));
        },
        errorBuilder: (_, __, ___) => Container(color: Colors.grey[200],
            child: const Icon(Icons.image_not_supported, color: Colors.grey)));
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12)),
              child: _buildProductImage(product['image_url'] ?? ''),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    product['name'],
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatPrice(product['price']),
                    style: const TextStyle(
                      color: Color(0xFF1A6B6B),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}