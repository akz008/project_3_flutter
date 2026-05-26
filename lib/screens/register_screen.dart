import 'package:flutter/material.dart';
import 'package:project_3/services/api_service.dart';
import 'package:project_3/screens/login_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;

  static const Color _teal = Color(0xFF1A6B6B);

  Future<void> _daftar() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();
    final phone = _phoneController.text.trim();

    if (username.isEmpty || password.isEmpty || phone.isEmpty) {
      _showSnack('Semua field harus diisi!');
      return;
    }

    setState(() => _isLoading = true);

    try {
     
      final response = await ApiService.register(username, password, phone);

      if (response['message'] != null &&
          response['message'].toString().contains('berhasil')) {
        _showSnack('Akun berhasil dibuat! Silakan login.');
        _usernameController.clear();
        _passwordController.clear();
        _phoneController.clear();
      } else {
        _showSnack(response['message'] ?? 'Gagal membuat akun!');
      }
    } catch (e) {
      _showSnack('Gagal terhubung ke server. Periksa koneksi internet!');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  void _goToLogin() {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 40, bottom: 16),
              child: Text(
                'TOKO YAYANG',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: _teal,
                    letterSpacing: 2),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: _teal,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(50),
                    topRight: Radius.circular(50),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(
                        child: Text('Sign in',
                            style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                      ),
                      const SizedBox(height: 32),
                      _buildLabel('Username:'),
                      _buildInput(_usernameController),
                      const SizedBox(height: 16),
                      _buildLabel('Password:'),
                      _buildInput(_passwordController, obscure: true),
                      const SizedBox(height: 16),
                      _buildLabel('No. HP :'),
                      _buildInput(_phoneController,
                          keyboardType: TextInputType.phone),
                      const SizedBox(height: 32),
                      Center(
                        child: SizedBox(
                          width: 140,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _daftar,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: _teal,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20)),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Text('Daftar',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: GestureDetector(
                          onTap: _goToLogin,
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(color: Colors.white70),
                              children: [
                                TextSpan(text: 'Sudah memiliki akun? '),
                                TextSpan(
                                  text: 'Login',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(color: Colors.white, fontSize: 14)),
      );

  Widget _buildInput(TextEditingController controller,
          {bool obscure = false, TextInputType? keyboardType}) =>
      TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none),
        ),
      );
}