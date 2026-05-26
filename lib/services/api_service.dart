import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Ganti sesuai IP laptop/PC kamu
  static const String baseUrl = 'http://192.168.43.197:8000/api';

  // ================= TOKEN =================

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<Map<String, String>> authHeaders() async {
    final token = await getToken();

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ================= AUTH =================

  static Future<Map<String, dynamic>> register(
    String username,
    String password,
    String noHp,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'username': username,
        'password': password,
        'no_hp': noHp,
      }),
    );

    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    final data = jsonDecode(res.body);

    if (data['token'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', data['token']);
    }

    return data;
  }

  static Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> data,
  ) async {
    final res = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: await authHeaders(),
      body: jsonEncode(data),
    );

    return jsonDecode(res.body);
  }

  static Future<void> logout() async {
    await http.post(
      Uri.parse('$baseUrl/logout'),
      headers: await authHeaders(),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  // ================= PRODUCTS =================

  static Future<List<Map<String, dynamic>>> getAllProducts() async {
    final res = await http.get(
      Uri.parse('$baseUrl/products'),
      headers: await authHeaders(),
    );

    final List data = jsonDecode(res.body);
    return data.cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> getProductById(int id) async {
    final res = await http.get(
      Uri.parse('$baseUrl/products/$id'),
      headers: await authHeaders(),
    );

    return jsonDecode(res.body);
  }

  static Future<List<Map<String, dynamic>>> getProductsByCategory(
    String category,
  ) async {
    final res = await http.get(
      Uri.parse('$baseUrl/products/category/$category'),
      headers: await authHeaders(),
    );

    final List data = jsonDecode(res.body);
    return data.cast<Map<String, dynamic>>();
  }

  static Future<List<Map<String, dynamic>>> searchProducts(
    String keyword,
  ) async {
    final res = await http.get(
      Uri.parse('$baseUrl/products/search?q=$keyword'),
      headers: await authHeaders(),
    );

    final List data = jsonDecode(res.body);
    return data.cast<Map<String, dynamic>>();
  }

  // ================= CART =================

  static Future<List<Map<String, dynamic>>> getCart() async {
    final res = await http.get(
      Uri.parse('$baseUrl/cart'),
      headers: await authHeaders(),
    );

    final List data = jsonDecode(res.body);
    return data.cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> addToCart(
    int productId,
    int quantity,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/cart'),
      headers: await authHeaders(),
      body: jsonEncode({
        'product_id': productId,
        'quantity': quantity,
      }),
    );

    return jsonDecode(res.body);
  }

  static Future<void> updateCartQuantity(
    int cartId,
    int quantity,
  ) async {
    await http.put(
      Uri.parse('$baseUrl/cart/$cartId'),
      headers: await authHeaders(),
      body: jsonEncode({
        'quantity': quantity,
      }),
    );
  }

  static Future<void> updateCartSelected(
    int cartId,
    int selected,
  ) async {
    await http.put(
      Uri.parse('$baseUrl/cart/$cartId'),
      headers: await authHeaders(),
      body: jsonEncode({
        'selected': selected,
      }),
    );
  }

  static Future<void> deleteCartItem(int cartId) async {
    await http.delete(
      Uri.parse('$baseUrl/cart/$cartId'),
      headers: await authHeaders(),
    );
  }

  static Future<void> clearCart() async {
    await http.delete(
      Uri.parse('$baseUrl/cart'),
      headers: await authHeaders(),
    );
  }

  // ================= ORDERS =================

  static Future<Map<String, dynamic>> createOrder({
    required int totalAmount,
    required String paymentMethod,
    required String customerName,
    required String customerAddress,
    required List<Map<String, dynamic>> items,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/orders'),
      headers: await authHeaders(),
      body: jsonEncode({
        'total_amount': totalAmount,
        'payment_method': paymentMethod,
        'customer_name': customerName,
        'customer_address': customerAddress,
        'items': items,
      }),
    );

    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> getOrderById(int id) async {
    final res = await http.get(
      Uri.parse('$baseUrl/orders/$id'),
      headers: await authHeaders(),
    );

    return jsonDecode(res.body);
  }

  static Future<List<Map<String, dynamic>>> getOrdersByUser() async {
    final res = await http.get(
      Uri.parse('$baseUrl/orders'),
      headers: await authHeaders(),
    );

    final List data = jsonDecode(res.body);
    return data.cast<Map<String, dynamic>>();
  }

  static Future<void> updateOrderStatus(
    int orderId,
    String status, {
    String? paymentMethod,
  }) async {
    await http.put(
      Uri.parse('$baseUrl/orders/$orderId/status'),
      headers: await authHeaders(),
      body: jsonEncode({
        'payment_status': status,
        'payment_method': paymentMethod,
      }),
    );
  }
}