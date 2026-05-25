import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  final String baseUrl = _getBaseUrl();
  final String baseImageUrl = _getBaseImageUrl();

  static String _getBaseUrl() {
    if (kIsWeb) {
      return "http://127.0.0.1:8000/api/v1";
    } else if (Platform.isAndroid) {
      return "http://10.0.2.2:8000/api/v1";
    } else if (Platform.isIOS) {
      return "http://127.0.0.1:8000/api/v1";
    } else {
      return "http://192.168.1.5:8000/api/v1";
    }
  }

  static String _getBaseImageUrl() {
    if (kIsWeb) {
      return "http://127.0.0.1:8000/storage/products/";
    } else if (Platform.isAndroid) {
      return "http://10.0.2.2:8000/storage/products/";
    } else if (Platform.isIOS) {
      return "http://127.0.0.1:8000/storage/products/";
    } else {
      return "http://192.168.1.5:8000/storage/products/";
    }
  }

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // 1. GET: Ambil Semua Produk (Proteksi Format HTML Menggunakan Substring)
  Future<List<dynamic>> getAllProducts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      final response = await http.get(
        Uri.parse('$baseUrl/products'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      debugPrint('--- DEBUG GET PRODUCTS ---');
      debugPrint('URL yang ditembak: $baseUrl/products');
      debugPrint('Status Code Produk: ${response.statusCode}');

      // PERBAIKAN OTOMATIS: Menggunakan substring yang valid untuk tipe data String
      if (response.body.startsWith('<!doctype') ||
          response.body.startsWith('<html')) {
        debugPrint('Kritis: Server mengirim HTML balik, bukan JSON!');
        String potonganHtml = response.body.length > 200
            ? response.body.substring(0, 200)
            : response.body;
        debugPrint('Potongan Isi HTML: $potonganHtml...');
        throw Exception(
          'Server merespon dengan halaman HTML (Rute salah / internal server error). Cek Debug Console!',
        );
      }

      debugPrint('Response Body Produk: ${response.body}');

      if (response.statusCode == 200) {
        final dynamic responseData = json.decode(response.body);

        List<dynamic> products = [];
        if (responseData is List) {
          products = responseData;
        } else if (responseData is Map && responseData.containsKey('data')) {
          products = responseData['data'] ?? [];
        } else if (responseData is Map) {
          products = responseData['products'] ?? [];
        }

        return products.map((item) {
          String rawImage =
              item['image'] ?? item['foto_produk'] ?? item['foto'] ?? '';
          if (!rawImage.startsWith('http') && rawImage.isNotEmpty) {
            item['image'] = '$baseImageUrl$rawImage';
          }
          return item;
        }).toList();
      } else {
        throw Exception(
          'Gagal memuat produk backend. Status: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('Error pada getAllProducts: $e');
      rethrow;
    }
  }

  // 2. GET: Ambil Detail Produk
  Future<Map<String, dynamic>> getProductDetail(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/$id'),
        headers: {'Accept': 'application/json'},
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> item = json.decode(response.body);
        String rawImage = item['image'] ?? '';
        if (!rawImage.startsWith('http')) {
          item['image'] = '$baseImageUrl$rawImage';
        }
        return item;
      } else {
        throw Exception('Gagal memuat detail produk');
      }
    } catch (e) {
      throw Exception('Error detail produk: $e');
    }
  }

  // 3. GET: Ambil Semua Kategori
  Future<List<dynamic>> getAllCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/categories'),
        headers: {'Accept': 'application/json'},
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        return responseData['data'] ?? [];
      } else {
        throw Exception('Gagal memuat kategori');
      }
    } catch (e) {
      throw Exception('Error kategori: $e');
    }
  }

  // 4. GET: Ambil Produk berdasarkan Kategori
  Future<List<dynamic>> getProductsByCategory(String categoryId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/category/$categoryId'),
        headers: {'Accept': 'application/json'},
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        return responseData['data'] ?? [];
      } else {
        throw Exception('Gagal memuat produk kategori');
      }
    } catch (e) {
      throw Exception('Error produk kategori: $e');
    }
  }

  // 5. POST: Login User
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({'login': email.trim(), 'password': password.trim()}),
      );

      final Map<String, dynamic> responseData = json.decode(response.body);

      if (response.statusCode == 200 &&
          responseData.containsKey('access_token')) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', responseData['access_token']);
        return responseData;
      } else {
        if (responseData.containsKey('errors')) {
          throw Exception(
            'Validasi gagal: ${responseData['errors'].toString()}',
          );
        }
        throw Exception(
          responseData['message'] ?? 'Email atau password salah.',
        );
      }
    } catch (e) {
      debugPrint("Error pada fungsi login ApiService: $e");
      rethrow;
    }
  }

  // 6. POST: Register User
  Future<Map<String, dynamic>> register({
    required String name,
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'name': name.trim(),
          'username': username.trim().toLowerCase(),
          'email': email.trim(),
          'no_telepon': phone.trim(),
          'password': password.trim(),
        }),
      );

      final Map<String, dynamic> responseData = json.decode(response.body);
      if (response.statusCode == 201 || response.statusCode == 200) {
        return responseData;
      } else {
        if (responseData.containsKey('errors')) {
          final errors = responseData['errors'] as Map<String, dynamic>;
          String message = errors.values.map((v) => (v as List).join(', ')).join('\n');
          throw Exception(message);
        }
        throw Exception(responseData['message'] ?? 'Register gagal');
      }
    } catch (e) {
      rethrow;
    }
  }

  // 7. GET: Ambil Data User/Profile
  Future<Map<String, dynamic>> getUserProfile(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/profile'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Gagal memuat profil');
      }
    } catch (e) {
      throw Exception('Error profil: $e');
    }
  }

  // 8. PUT: Update User
  Future<Map<String, dynamic>> updateUser(
    int userId,
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await _getHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl/profile/update'),
        headers: headers,
        body: json.encode(data),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Gagal update profil');
      }
    } catch (e) {
      throw Exception('Error update: $e');
    }
  }

  // 9. DELETE: Hapus Cart Item
  Future<Map<String, dynamic>> deleteCart(int cartId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl/cart/$cartId'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Gagal menghapus keranjang');
      }
    } catch (e) {
      throw Exception('Error hapus keranjang: $e');
    }
  }

  // 11. GET: Ambil Keranjang User
  Future<List<dynamic>> getUserCart(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/cart'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        return responseData['data'] ?? [];
      } else {
        throw Exception('Gagal memuat keranjang');
      }
    } catch (e) {
      throw Exception('Error memuat keranjang: $e');
    }
  }

  // 10. POST: Checkout
  Future<Map<String, dynamic>> checkout(
    int userId,
    List<Map<String, dynamic>> products,
  ) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/cart'),
        headers: headers,
        body: json.encode({'userId': userId, 'products': products}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Gagal membuat pesanan');
      }
    } catch (e) {
      throw Exception('Error checkout: $e');
    }
  }
}
