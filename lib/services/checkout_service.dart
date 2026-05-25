import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class CheckoutService {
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

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    return {'Accept': 'application/json', 'Authorization': 'Bearer $token'};
  }

  Future<Map<String, dynamic>> getCheckoutOptions() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/checkout/options'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      debugPrint("Error Fetch Checkout Options: ${response.statusCode}");
      throw Exception('Gagal memuat opsi checkout');
    }
  }

  Future<Map<String, dynamic>> processCheckout({
    required int alamatId,
    required int ekspedisiId,
    required int metodeId,
    List<int>? cartIds,
    int? detailProdukId,
    int? jumlah,
  }) async {
    final tokenHeaders = await _getHeaders();
    final Map<String, String> headers = {
      ...tokenHeaders,
      'Content-Type': 'application/json',
    };

    final Map<String, dynamic> body = {
      'alamat_id': alamatId,
      'ekspedisi_id': ekspedisiId,
      'metode_id': metodeId,
    };

    if (cartIds != null && cartIds.isNotEmpty) {
      body['cart_ids'] = cartIds;
    }
    if (detailProdukId != null) {
      body['detail_produk_id'] = detailProdukId;
      body['jumlah'] = jumlah ?? 1;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/checkout'),
      headers: headers,
      body: json.encode(body),
    );

    final responseData = json.decode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return responseData;
    } else {
      debugPrint("Error Process Checkout: ${response.statusCode} - ${response.body}");
      throw Exception(responseData['message'] ?? 'Gagal memproses checkout');
    }
  }

  Future<Map<String, dynamic>> uploadPaymentProof(String kodeTransaksi, String proofFilePath) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/payment/$kodeTransaksi/upload-proof'),
    );

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.files.add(
      await http.MultipartFile.fromPath(
        'bukti_pembayaran',
        proofFilePath,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final responseData = json.decode(response.body);

    if (response.statusCode == 200) {
      return responseData;
    } else {
      debugPrint("Error Upload Payment Proof: ${response.statusCode} - ${response.body}");
      throw Exception(responseData['message'] ?? 'Gagal mengunggah bukti pembayaran');
    }
  }

  Future<Map<String, dynamic>> confirmPayment(String kodeTransaksi) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/payment/$kodeTransaksi/confirm'),
      headers: headers,
    );

    final responseData = json.decode(response.body);
    if (response.statusCode == 200) {
      return responseData;
    } else {
      debugPrint("Error Confirm Payment: ${response.statusCode} - ${response.body}");
      throw Exception(responseData['message'] ?? 'Gagal konfirmasi pembayaran');
    }
  }

  Future<List<dynamic>> getOrders(String status) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/orders?status=$status'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = json.decode(response.body);
      if (responseData['success'] == true) {
        return responseData['data'];
      }
      throw Exception(responseData['message'] ?? 'Gagal memuat daftar pesanan');
    } else {
      debugPrint("Error Get Orders: ${response.statusCode}");
      throw Exception('Gagal memuat daftar pesanan');
    }
  }

  Future<Map<String, dynamic>> getOrderTracking(String orderId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/orders/$orderId/tracking'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = json.decode(response.body);
      if (responseData['success'] == true) {
        return responseData['data'];
      }
      throw Exception(responseData['message'] ?? 'Gagal memuat pelacakan pesanan');
    } else {
      debugPrint("Error Get Order Tracking: ${response.statusCode}");
      throw Exception('Gagal memuat pelacakan pesanan');
    }
  }

  Future<Map<String, dynamic>> completeOrder(String orderId) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/orders/$orderId/complete'),
      headers: headers,
    );

    final responseData = json.decode(response.body);
    if (response.statusCode == 200) {
      return responseData;
    } else {
      debugPrint("Error Complete Order: ${response.statusCode} - ${response.body}");
      throw Exception(responseData['message'] ?? 'Gagal menyelesaikan pesanan');
    }
  }

  Future<List<dynamic>> getNotifications() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/notifications'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = json.decode(response.body);
      if (responseData['success'] == true) {
        return responseData['data'];
      }
      throw Exception(responseData['message'] ?? 'Gagal memuat notifikasi');
    } else {
      debugPrint("Error Get Notifications: ${response.statusCode}");
      throw Exception('Gagal memuat notifikasi');
    }
  }

  Future<void> markNotificationAsRead(int id) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/notifications/$id/read'),
      headers: headers,
    );

    if (response.statusCode != 200) {
      debugPrint("Error Mark Notification As Read: ${response.statusCode}");
      throw Exception('Gagal menandai notifikasi');
    }
  }

  Future<void> markAllNotificationsAsRead() async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/notifications/read-all'),
      headers: headers,
    );

    if (response.statusCode != 200) {
      debugPrint("Error Mark All Notifications As Read: ${response.statusCode}");
      throw Exception('Gagal menandai semua notifikasi');
    }
  }
}
