// --- BAGIAN INI WAJIB ADA (JANGAN DIHAPUS) ---
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
// ---------------------------------------------

class CartService {
  final String baseUrl = _getBaseUrl();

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

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token') ?? prefs.getString('token');
    if (token == null) {
      throw Exception('Token tidak ditemukan, silakan login kembali.');
    }
    return token;
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> getCart() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/cart'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      return jsonResponse;
    } else {
      throw Exception('Gagal memuat keranjang: ${response.statusCode}');
    }
  }

  Future<void> addToCart(int produkId, int quantity, {int? detailProdukId}) async {
    final headers = await _getHeaders();
    final Map<String, dynamic> bodyMap = {
      'product_id': produkId,
      'jumlah': quantity,
    };
    if (detailProdukId != null) {
      bodyMap['detail_produk_id'] = detailProdukId;
    }
    final response = await http.post(
      Uri.parse('$baseUrl/cart'),
      headers: headers,
      body: json.encode(bodyMap), // Menyesuaikan key dengan API temanmu
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      final error = json.decode(response.body);
      throw Exception(error['message'] ?? 'Gagal menambah produk');
    }
  }

  Future<void> updateCartItem(int cartItemId, int quantity) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/cart/$cartItemId'),
      headers: headers,
      body: json.encode({'jumlah': quantity}),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal update keranjang');
    }
  }

  Future<void> deleteCartItem(int cartItemId) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/cart/$cartItemId'),
      headers: headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus item');
    }
  }
}
