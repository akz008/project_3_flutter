import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:project_3/services/api_service.dart';
import 'package:project_3/screens/chatbot_screen.dart';
import 'package:project_3/screens/login_screen.dart';
import 'package:project_3/screens/voucher_screen.dart';

class ProfileScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  static const Color _teal = Color(0xFF1A6B6B);
  bool _isEditing = false;
  bool _isLoading = false;
  late Map<String, dynamic> _userData;
  String? _photoPath;

  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _birthdateCtrl;

  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _userData      = Map<String, dynamic>.from(widget.user);
    _emailCtrl     = TextEditingController(text: _userData['email']     ?? '');
    _phoneCtrl     = TextEditingController(text: _userData['phone']     ?? _userData['no_hp'] ?? '');
    _addressCtrl   = TextEditingController(text: _userData['address']   ?? '');
    _birthdateCtrl = TextEditingController(text: _userData['birthdate'] ?? '');
    _photoPath     = _userData['photo'];

    _pulseCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _loadProfile();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _birthdateCtrl.dispose();
    super.dispose();
  }

  // ✅ Load dari API
  Future<void> _loadProfile() async {
    try {
      final data = await ApiService.getProfile();
      setState(() {
        _userData           = data;
        _emailCtrl.text     = data['email']     ?? '';
        _phoneCtrl.text     = data['phone']     ?? data['no_hp'] ?? '';
        _addressCtrl.text   = data['address']   ?? '';
        _birthdateCtrl.text = data['birthdate'] ?? '';
        _photoPath          = data['photo'];
      });
    } catch (e) {
      // Gagal load, pakai data dari widget.user
    }
  }

  // ✅ Simpan ke API
  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.updateProfile({
        'email':     _emailCtrl.text.trim(),
        'phone':     _phoneCtrl.text.trim(),
        'address':   _addressCtrl.text.trim(),
        'birthdate': _birthdateCtrl.text.trim(),
      });

      setState(() {
        _userData = response['user'] ?? _userData;
        _userData['email']     = _emailCtrl.text.trim();
        _userData['phone']     = _phoneCtrl.text.trim();
        _userData['address']   = _addressCtrl.text.trim();
        _userData['birthdate'] = _birthdateCtrl.text.trim();
        _isEditing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil berhasil diperbarui!'),
            backgroundColor: Color(0xFF4CAF50),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memperbarui profil. Cek koneksi!'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      setState(() => _photoPath = picked.path);
      await ApiService.updateProfile({'photo': picked.path});
      setState(() => _userData['photo'] = picked.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto profil berhasil diperbarui!'),
            backgroundColor: Color(0xFF4CAF50),
          ),
        );
      }
    }
  }

  Future<void> _pickBirthdate() async {
    if (!_isEditing) return;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _userData['birthdate'] != null
          ? DateTime.tryParse(_userData['birthdate']) ?? DateTime(2000)
          : DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: now,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: _teal)),
        child: child!,
      ),
    );
    if (picked != null) {
      final formatted =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() => _birthdateCtrl.text = formatted);
    }
  }

  void _logout() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Konfirmasi Logout',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ApiService.logout();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                    builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[400],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  Widget _buildAiButton() {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(
              builder: (_) => ChatbotScreen(user: widget.user))),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ScaleTransition(
              scale: _pulseAnim,
              child: Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.25),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Container(
              width: 34, height: 34,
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
                    blurRadius: 8, spreadRadius: 1,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.smart_toy_rounded,
                      color: Colors.white, size: 14),
                  Text('AI',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 8,
                          height: 1)),
                ],
              ),
            ),
            Positioned(
              right: 1, top: 1,
              child: Container(
                width: 9, height: 9,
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
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: _teal,
                borderRadius: BorderRadius.circular(6)),
            child: const Icon(Icons.arrow_back,
                color: Colors.white, size: 18),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('PROFILE',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          _buildAiButton(),
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined,
                color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Avatar & Nama ──
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _pickPhoto,
                    child: Stack(
                      children: [
                        Container(
                          width: 64, height: 64,
                          decoration: BoxDecoration(
                              color: Colors.grey[400],
                              shape: BoxShape.circle),
                          clipBehavior: Clip.antiAlias,
                          child: _photoPath != null &&
                                  File(_photoPath!).existsSync()
                              ? Image.file(File(_photoPath!),
                                  fit: BoxFit.cover,
                                  width: 64, height: 64)
                              : const Icon(Icons.person,
                                  size: 40, color: Colors.white),
                        ),
                        Positioned(
                          right: 0, bottom: 0,
                          child: Container(
                            width: 22, height: 22,
                            decoration: BoxDecoration(
                              color: _teal,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.white, width: 1.5),
                            ),
                            child: const Icon(Icons.camera_alt,
                                size: 12, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(_userData['username'] ?? 'Nama user',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),

            // ── Info Card ──
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              if (_isEditing) {
                                _saveProfile();
                              } else {
                                setState(() => _isEditing = true);
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 16, height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2))
                            : Text(
                                _isEditing ? 'Simpan' : 'Edit',
                                style: TextStyle(
                                    color: _isEditing
                                        ? _teal
                                        : Colors.black),
                              ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _buildInfoRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: _userData['email'] ?? '-',
                    controller: _emailCtrl,
                  ),
                  const Divider(height: 1),
                  _buildInfoRow(
                    icon: Icons.phone_outlined,
                    label: 'Nomor Handphone',
                    value: _userData['phone'] ?? _userData['no_hp'] ?? '-',
                    controller: _phoneCtrl,
                  ),
                  const Divider(height: 1),
                  _buildInfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Alamat',
                    value: _userData['address'] ?? '-',
                    controller: _addressCtrl,
                    multiline: true,
                  ),
                  const Divider(height: 1),
                  GestureDetector(
                    onTap: _pickBirthdate,
                    child: _buildInfoRow(
                      icon: Icons.cake_outlined,
                      label: 'Tanggal Lahir',
                      value: _userData['birthdate'] ?? '-',
                      controller: _birthdateCtrl,
                      isDateField: true,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Tombol Voucher ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => VoucherScreen(user: _userData)),
                  ),
                  icon: const Icon(Icons.local_offer_outlined, color: _teal),
                  label: const Text('Voucher Saya 🎁',
                      style: TextStyle(
                          color: _teal, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: _teal, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Tombol Logout ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _logout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  child: const Text('LOG OUT',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, letterSpacing: 1)),
                ),
              ),
            ),
            const SizedBox(height: 12),

            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.phone, size: 14, color: Colors.grey),
                SizedBox(width: 4),
                Text('Customer Service: 0836-3729-6183',
                    style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required TextEditingController controller,
    bool multiline = false,
    bool isDateField = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: _teal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                _isEditing
                    ? isDateField
                        ? GestureDetector(
                            onTap: _pickBirthdate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey[300]!),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      controller.text.isEmpty
                                          ? 'Pilih tanggal lahir'
                                          : controller.text,
                                      style: TextStyle(
                                          fontSize: 13,
                                          color: controller.text.isEmpty
                                              ? Colors.grey
                                              : Colors.black87),
                                    ),
                                  ),
                                  const Icon(Icons.calendar_today,
                                      size: 16, color: _teal),
                                ],
                              ),
                            ),
                          )
                        : TextFormField(
                            controller: controller,
                            maxLines: multiline ? 3 : 1,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide:
                                    BorderSide(color: Colors.grey[300]!),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide:
                                    BorderSide(color: Colors.grey[300]!),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: const BorderSide(color: _teal),
                              ),
                              isDense: false,
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          )
                    : Text(
                        value.isEmpty ? '-' : value,
                        style: const TextStyle(
                            fontSize: 13, color: Colors.black87),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}