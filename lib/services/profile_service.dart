import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class ProfileService {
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

  Future<Map<String, dynamic>> getProfile() async {
    final response = await http.get(
      Uri.parse('$baseUrl/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      debugPrint("Error Profile: ${response.statusCode} - ${response.body}");
      throw Exception('Gagal mengambil profil: ${response.statusCode}');
    }
  }

  Future<bool> updateProfile(
    String name,
    String email,
    String phone, {
    File? photo,
    bool deletePhoto = false,
  }) async {
    final headers = await _getHeaders();

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/profile/update'),
    );
    request.headers.addAll(headers);

    request.fields['_method'] = 'PUT';
    request.fields['name'] = name;
    request.fields['email'] = email;

    // --- TRIK AMAN: Kirim pakai dua nama sekaligus ---
    request.fields['phone'] = phone;
    request.fields['no_hp'] = phone;

    if (deletePhoto) {
      request.fields['remove_photo'] = 'true';
    } else if (photo != null) {
      request.files.add(await http.MultipartFile.fromPath('photo', photo.path));
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return true;
      } else {
        debugPrint(
          "Error Update Profile: ${response.statusCode} - ${response.body}",
        );
        return false;
      }
    } catch (e) {
      debugPrint("Exception Update Profile: $e");
      return false;
    }
  }

  Future<void> addAlamat(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/profile/alamat'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: json.encode(data),
    );
    if (response.statusCode != 200) {
      throw Exception('Gagal menambah alamat');
    }
  }

  Future<void> updateAlamat(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile/alamat/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: json.encode(data),
    );

    if (response.statusCode != 200) {
      debugPrint(
        "Error Update Alamat: ${response.statusCode} - ${response.body}",
      );
      throw Exception('Gagal memperbarui alamat');
    }
  }

  Future<void> destroyAlamat(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/profile/alamat/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus alamat');
    }
  }

  Future<void> setMainAddress(int id) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile/alamat/$id/utama'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
    );

    if (response.statusCode != 200) {
      debugPrint("Error Set Utama: ${response.statusCode} - ${response.body}");
      throw Exception('Gagal mengatur alamat utama');
    }
  }

  // --- FUNGSI MENGAMBIL RATING TOKO ---
  Future<Map<String, dynamic>> getStoreRating() async {
    final headers = await _getHeaders();
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/store-rating'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {'average_rating': 0.0, 'total_reviews': 0};
      }
    } catch (e) {
      debugPrint("Gagal mengambil rating: $e");
      return {'average_rating': 0.0, 'total_reviews': 0};
    }
  }

  // --- FUNGSI MENGIRIM RATING TOKO ---
  Future<bool> postStoreRating(int rating, String review) async {
    final headers = await _getHeaders();
    headers['Content-Type'] = 'application/json';

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/store-rating'),
        headers: headers,
        body: json.encode({'rating': rating, 'review': review}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        debugPrint(
          "Error Post Rating: ${response.statusCode} - ${response.body}",
        );
        return false;
      }
    } catch (e) {
      debugPrint("Exception Post Rating: $e");
      return false;
    }
  }

  Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/profile/change-password'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: json.encode({
        'old_password': oldPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      }),
    );

    final Map<String, dynamic> responseData = json.decode(response.body);
    if (response.statusCode == 200) {
      return responseData;
    } else {
      if (responseData.containsKey('errors')) {
        final errors = responseData['errors'] as Map<String, dynamic>;
        String message = errors.values.map((v) => (v as List).join(', ')).join('\n');
        throw Exception(message);
      }
      throw Exception(responseData['message'] ?? 'Gagal mengubah password');
    }
  }

  Future<List<dynamic>> getPaymentAccounts() async {
    final response = await http.get(
      Uri.parse('$baseUrl/profile/payment-accounts'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = json.decode(response.body);
      return responseData['data'] ?? [];
    } else {
      throw Exception('Gagal mengambil akun pembayaran');
    }
  }

  Future<List<dynamic>> getPaymentMethods() async {
    final response = await http.get(
      Uri.parse('$baseUrl/profile/payment-methods'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = json.decode(response.body);
      return responseData['data'] ?? [];
    } else {
      throw Exception('Gagal mengambil metode pembayaran');
    }
  }

  Future<void> addPaymentAccount({
    required int metodeId,
    required String nomorAkun,
    required String namaAkun,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/profile/payment-accounts'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: json.encode({
        'metode_id': metodeId,
        'nomor_akun': nomorAkun,
        'nama_akun': namaAkun,
      }),
    );

    final Map<String, dynamic> responseData = json.decode(response.body);
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception(responseData['message'] ?? 'Gagal menambahkan akun pembayaran');
    }
  }

  Future<void> deletePaymentAccount(int accountId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/profile/payment-accounts/$accountId'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
    );

    if (response.statusCode != 200) {
      final Map<String, dynamic> responseData = json.decode(response.body);
      throw Exception(responseData['message'] ?? 'Gagal menghapus akun pembayaran');
    }
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }
}
