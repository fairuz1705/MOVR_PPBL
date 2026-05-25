import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/product_model.dart';
import '../models/category_model.dart' as cat;
import 'package:flutter/foundation.dart';

class ProductService {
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

  // --- Helper Function ---
  List<Product> _parseProductList(dynamic jsonResponse) {
    List<dynamic> data;
    if (jsonResponse is Map<String, dynamic> &&
        jsonResponse.containsKey('data')) {
      data = jsonResponse['data'];
    } else if (jsonResponse is List) {
      data = jsonResponse;
    } else {
      return [];
    }

    return data.map((item) {
      String rawImage = item['image'] ?? '';

      // Jika image belum berupa URL lengkap, tambahkan baseImageUrl
      if (!rawImage.startsWith('http')) {
        item['image'] = '$baseImageUrl$rawImage';
      }

      return Product.fromJson(item);
    }).toList();
  }

  Future<List<Product>> getAllProducts() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products'),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final dynamic jsonResponse = json.decode(response.body);
        return _parseProductList(jsonResponse);
      } else {
        throw Exception('Gagal memuat produk: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint("Error Service getAllProducts: $e");
      throw Exception('Error koneksi: $e');
    }
  }

  Future<List<Product>> getProductsByCategory(int categoryId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/category/$categoryId'),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final dynamic jsonResponse = json.decode(response.body);
        return _parseProductList(jsonResponse);
      } else {
        throw Exception('Gagal memuat produk kategori: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error kategori: $e');
    }
  }

  Future<List<cat.ProductCategory>> getAllCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/categories'),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final dynamic jsonResponse = json.decode(response.body);
        List<dynamic> categories = [];

        if (jsonResponse is Map<String, dynamic> &&
            jsonResponse.containsKey('data')) {
          categories = jsonResponse['data'];
        } else if (jsonResponse is List) {
          categories = jsonResponse;
        } else {
          throw Exception('Format response tidak sesuai');
        }

        return categories
            .map(
              (catItem) =>
                  cat.ProductCategory.fromJson(catItem as Map<String, dynamic>),
            )
            .toList();
      } else {
        throw Exception('Gagal memuat kategori: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error getAllCategories: $e');
      throw Exception('Error kategori: $e');
    }
  }
}
