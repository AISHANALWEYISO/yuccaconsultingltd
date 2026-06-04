import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/soil_scan.dart'; // ✅ Required for SoilScan CRUD

class ApiService {
  // ─────────────────────────────────────────────────────────────
  // 🔧 DYNAMIC IP CONFIGURATION
  // ─────────────────────────────────────────────────────────────
  String get _devIp =>
      const String.fromEnvironment('DEV_IP', defaultValue: '192.168.1.112');
  bool get _isEmulator =>
      const bool.fromEnvironment('IS_EMULATOR', defaultValue: false);

  // 🌐 Base URL resolver for Web, Android Emulator, and Physical Device
  String get baseUrl {
    if (kIsWeb) return 'http://localhost:5001/api';
    try {
      if (Platform.isAndroid) {
        if (_isEmulator) return 'http://10.0.2.2:5001/api';
        return 'http://$_devIp:5001/api';
      }
    } catch (_) {}
    return 'http://localhost:5001/api';
  }

  // ─────────────────────────────────────────────────────────────
  // 🔐 SHARED HEADERS HELPER
  // ─────────────────────────────────────────────────────────────
  Future<Map<String, String>> _getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  // ─────────────────────────────────────────────────────────────
  // 🔐 AUTHENTICATION METHODS
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', data['access_token'] ?? '');
        await prefs.setString('refresh_token', data['refresh_token'] ?? '');
        await prefs.setString('user', jsonEncode(data['user'] ?? {}));
        await prefs.setBool('isLoggedIn', true);
        return {'success': true, 'data': data};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'message': error['message'] ?? 'Login failed'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    int? age,
    String? usertype,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name,
              'email': email,
              'password': password,
              'confirm_password': confirmPassword,
              'age': age,
              'usertype': usertype ?? 'farmer',
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 201) {
        return {
          'success': true,
          'message': 'Account created successfully! Please sign in.'
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Registration failed'
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> sendOtp({required String email}) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/forgot-password/send-otp'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      return response.statusCode == 200
          ? {'success': true, 'message': data['message']}
          : {'success': false, 'message': data['message'] ?? 'Failed to send OTP'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/forgot-password/verify-otp'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'otp': otp}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      return (response.statusCode == 200 && data['success'] == true)
          ? {'success': true, 'message': data['message']}
          : {'success': false, 'message': data['message'] ?? 'Invalid OTP'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/forgot-password/reset'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'new_password': newPassword,
              'confirm_password': confirmPassword,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      return response.statusCode == 200
          ? {'success': true, 'message': data['message']}
          : {'success': false, 'message': data['message'] ?? 'Password reset failed'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 👤 SESSION MANAGEMENT
  // ─────────────────────────────────────────────────────────────

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user');
    await prefs.setBool('isLoggedIn', false);
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isLoggedIn') ?? false;
  }

  Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('user');
    if (userJson != null) return jsonDecode(userJson);
    return null;
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  /// Checks if the currently stored user is admin or superadmin.
  Future<bool> isAdmin() async {
    final user = await getUser();
    if (user == null) return false;
    final role = (user['role'] ?? user['usertype'] ?? '')
        .toString()
        .toLowerCase()
        .trim();
    if (role == 'admin' || role == 'superadmin') return true;
    if (user['is_admin'] == true) return true;
    return false;
  }

  // ─────────────────────────────────────────────────────────────
  // 🖼️ PROFILE MANAGEMENT
  // ─────────────────────────────────────────────────────────────

  Future<String?> uploadProfileImage(File imageFile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/user/upload-profile-image'),
      );
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.files.add(
        await http.MultipartFile.fromPath('profile_image', imageFile.path),
      );

      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final user = await getUser();
        if (user != null && data['image_url'] != null) {
          user['profile_image'] = data['image_url'];
          await prefs.setString('user', jsonEncode(user));
        }
        return data['image_url'] as String?;
      } else {
        throw Exception('Failed to upload: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateUserProfile({
    String? name,
    String? email,
    String? phone,
    String? profileImage,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');

      final response = await http
          .patch(
            Uri.parse('$baseUrl/user/profile'),
            headers: {
              'Content-Type': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              if (name != null) 'name': name,
              if (email != null) 'email': email,
              if (phone != null) 'phone': phone,
              if (profileImage != null) 'profile_image': profileImage,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final user = await getUser();
        if (user != null) {
          if (name != null) user['name'] = name;
          if (email != null) user['email'] = email;
          if (phone != null) user['phone'] = phone;
          if (profileImage != null) user['profile_image'] = profileImage;
          await prefs.setString('user', jsonEncode(user));
        }
        return {'success': true, 'message': data['message'] ?? 'Profile updated'};
      } else {
        return {'success': false, 'message': data['message'] ?? 'Update failed'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 🌱 SOIL SCANNER - EXISTING METHODS
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> checkSoilScannerCredits() async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/user/soil-scanner-access'),
            headers: await _getHeaders(),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> getSoilScanHistory() async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/soil/history'),
            headers: await _getHeaders(),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'scans': [], 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> analyzeSoilImage({
    required File imageFile,
    required String region,
    required String season,
  }) async {
    try {
      final headers = await _getHeaders();
      var request =
          http.MultipartRequest('POST', Uri.parse('$baseUrl/soil/analyze'));
      request.headers.addAll(headers);
      request.files
          .add(await http.MultipartFile.fromPath('image', imageFile.path));
      request.fields['region'] = region;
      request.fields['season'] = season;

      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['error'] ?? error['message'] ?? 'Analysis failed'
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 🌱 SOIL SCANNER - NEW CRUD METHODS FOR DASHBOARD ✅
  // ─────────────────────────────────────────────────────────────

  /// GET all soil scans for dashboard
  Future<List<SoilScan>> getScans() async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/soil-scans'),
            headers: await _getHeaders(),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => SoilScan.fromJson(json)).toList();
      } else if (response.statusCode == 404) {
        return []; // No scans yet
      }
      throw Exception('Failed to load scans: ${response.statusCode}');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  /// CREATE new soil scan
  Future<SoilScan> createScan(SoilScan scan) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/soil-scans'),
            headers: await _getHeaders(),
            body: jsonEncode(scan.toJson()),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 201 || response.statusCode == 200) {
        return SoilScan.fromJson(jsonDecode(response.body));
      }
      throw Exception('Failed to create scan: ${response.statusCode}');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  /// UPDATE existing soil scan
  Future<void> updateScan(SoilScan scan) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/soil-scans/${scan.id}'),
            headers: await _getHeaders(),
            body: jsonEncode(scan.toJson()),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to update scan: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  /// DELETE soil scan by ID
  Future<void> deleteScan(int id) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/soil-scans/$id'),
            headers: await _getHeaders(),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to delete scan: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 💡 TIPS — CRUD FOR ADMIN
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getAllTips({String? category}) async {
    try {
      String url = '$baseUrl/tips/';
      if (category != null && category != 'All') {
        url += '?category=${Uri.encodeComponent(category)}';
      }
      final response = await http
          .get(Uri.parse(url),
              headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200
          ? jsonDecode(response.body)
          : {'success': false, 'message': 'Failed to fetch tips'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> getTipById(int tipId) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/tips/$tipId'),
              headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200
          ? jsonDecode(response.body)
          : {'success': false, 'message': 'Tip not found'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> createTip({
    required String title,
    required String content,
    required String category,
    String? imageUrl,
    File? imageFile,
  }) async {
    try {
      final headers = await _getHeaders();
      if (imageFile != null) {
        var request =
            http.MultipartRequest('POST', Uri.parse('$baseUrl/tips/'));
        request.headers.addAll(headers);
        request.fields['title'] = title;
        request.fields['content'] = content;
        request.fields['category'] = category;
        request.files
            .add(await http.MultipartFile.fromPath('image', imageFile.path));
        final sr = await request.send().timeout(const Duration(seconds: 30));
        return jsonDecode((await http.Response.fromStream(sr)).body);
      } else {
        final response = await http
            .post(
              Uri.parse('$baseUrl/tips/'),
              headers: headers,
              body: jsonEncode({
                'title': title,
                'content': content,
                'category': category,
                if (imageUrl != null) 'image_url': imageUrl,
              }),
            )
            .timeout(const Duration(seconds: 15));
        return jsonDecode(response.body);
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> updateTip({
    required int tipId,
    String? title,
    String? content,
    String? category,
    String? imageUrl,
    File? imageFile,
  }) async {
    try {
      final headers = await _getHeaders();
      if (imageFile != null) {
        var request =
            http.MultipartRequest('PUT', Uri.parse('$baseUrl/tips/$tipId'));
        request.headers.addAll(headers);
        if (title != null) request.fields['title'] = title;
        if (content != null) request.fields['content'] = content;
        if (category != null) request.fields['category'] = category;
        request.files
            .add(await http.MultipartFile.fromPath('image', imageFile.path));
        final sr = await request.send().timeout(const Duration(seconds: 30));
        return jsonDecode((await http.Response.fromStream(sr)).body);
      } else {
        final response = await http
            .put(
              Uri.parse('$baseUrl/tips/$tipId'),
              headers: headers,
              body: jsonEncode({
                if (title != null) 'title': title,
                if (content != null) 'content': content,
                if (category != null) 'category': category,
                if (imageUrl != null) 'image_url': imageUrl,
              }),
            )
            .timeout(const Duration(seconds: 15));
        return jsonDecode(response.body);
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteTip(int tipId) async {
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl/tips/$tipId'),
              headers: await _getHeaders())
          .timeout(const Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<int> getTipsCount() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/tips/count'),
              headers: await _getHeaders())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['count'] ?? data['total'] ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  // ─────────────────────────────────────────────────────────────
  // 🦠 DISEASES — CRUD FOR ADMIN
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDiseases({String? search}) async {
    try {
      String url = '$baseUrl/diseases/';
      if (search != null && search.isNotEmpty) {
        url += '?search=${Uri.encodeComponent(search)}';
      }
      final response = await http
          .get(Uri.parse(url),
              headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200
          ? jsonDecode(response.body)
          : {'success': false, 'message': 'Failed to fetch diseases'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> getDiseaseById(int diseaseId) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/diseases/$diseaseId'),
              headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200
          ? jsonDecode(response.body)
          : {'success': false, 'message': 'Disease not found'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> createDisease({
    required String name,
    String? description,
    String? signs,
    String? prevention,
    String? treatment,
    String? imageUrl,
    File? imageFile,
  }) async {
    try {
      final headers = await _getHeaders();
      if (imageFile != null) {
        var request =
            http.MultipartRequest('POST', Uri.parse('$baseUrl/diseases/'));
        request.headers.addAll(headers);
        request.fields['name'] = name;
        if (description != null) request.fields['description'] = description;
        if (signs != null) request.fields['signs'] = signs;
        if (prevention != null) request.fields['prevention'] = prevention;
        if (treatment != null) request.fields['treatment'] = treatment;
        request.files
            .add(await http.MultipartFile.fromPath('image', imageFile.path));
        final sr = await request.send().timeout(const Duration(seconds: 30));
        return jsonDecode((await http.Response.fromStream(sr)).body);
      } else {
        final response = await http
            .post(
              Uri.parse('$baseUrl/diseases/'),
              headers: headers,
              body: jsonEncode({
                'name': name,
                if (description != null) 'description': description,
                if (signs != null) 'signs': signs,
                if (prevention != null) 'prevention': prevention,
                if (treatment != null) 'treatment': treatment,
                if (imageUrl != null) 'image_url': imageUrl,
              }),
            )
            .timeout(const Duration(seconds: 15));
        return jsonDecode(response.body);
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> updateDisease({
    required int diseaseId,
    String? name,
    String? description,
    String? signs,
    String? prevention,
    String? treatment,
    String? imageUrl,
    File? imageFile,
  }) async {
    try {
      final headers = await _getHeaders();
      if (imageFile != null) {
        var request = http.MultipartRequest(
            'PUT', Uri.parse('$baseUrl/diseases/$diseaseId'));
        request.headers.addAll(headers);
        if (name != null) request.fields['name'] = name;
        if (description != null) request.fields['description'] = description;
        if (signs != null) request.fields['signs'] = signs;
        if (prevention != null) request.fields['prevention'] = prevention;
        if (treatment != null) request.fields['treatment'] = treatment;
        request.files
            .add(await http.MultipartFile.fromPath('image', imageFile.path));
        final sr = await request.send().timeout(const Duration(seconds: 30));
        return jsonDecode((await http.Response.fromStream(sr)).body);
      } else {
        final response = await http
            .put(
              Uri.parse('$baseUrl/diseases/$diseaseId'),
              headers: headers,
              body: jsonEncode({
                if (name != null) 'name': name,
                if (description != null) 'description': description,
                if (signs != null) 'signs': signs,
                if (prevention != null) 'prevention': prevention,
                if (treatment != null) 'treatment': treatment,
                if (imageUrl != null) 'image_url': imageUrl,
              }),
            )
            .timeout(const Duration(seconds: 15));
        return jsonDecode(response.body);
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteDisease(int diseaseId) async {
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl/diseases/$diseaseId'),
              headers: await _getHeaders())
          .timeout(const Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<int> getDiseasesCount() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/diseases/count'),
              headers: await _getHeaders())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['count'] ?? data['total'] ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  // ─────────────────────────────────────────────────────────────
  // 🛒 MARKET — CRUD FOR ADMIN
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getMarketItems({
    String? category,
    String? search,
    double? minPrice,
    double? maxPrice,
  }) async {
    try {
      String url = '$baseUrl/market/';
      final params = <String, String>{};
      if (category != null && category != 'All') params['category'] = category;
      if (search != null && search.isNotEmpty) params['search'] = search;
      if (minPrice != null) params['min_price'] = minPrice.toString();
      if (maxPrice != null) params['max_price'] = maxPrice.toString();
      if (params.isNotEmpty) {
        url += '?' +
            params.entries
                .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
                .join('&');
      }
      final response = await http
          .get(Uri.parse(url),
              headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200
          ? jsonDecode(response.body)
          : {'success': false, 'message': 'Failed to fetch items'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> getMarketItemById(int itemId) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/market/$itemId'),
              headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200
          ? jsonDecode(response.body)
          : {'success': false, 'message': 'Item not found'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> createMarketItem({
    required String name,
    required String category,
    required double price,
    String? description,
    String unit = 'kg',
    int quantityAvailable = 0,
    String? sellerName,
    String? sellerPhone,
    String? sellerLocation,
    String? imageUrl,
    File? imageFile,
  }) async {
    try {
      final headers = await _getHeaders();
      if (imageFile != null) {
        var request =
            http.MultipartRequest('POST', Uri.parse('$baseUrl/market/'));
        request.headers.addAll(headers);
        request.fields['name'] = name;
        request.fields['category'] = category;
        request.fields['price'] = price.toString();
        request.fields['unit'] = unit;
        request.fields['quantity_available'] = quantityAvailable.toString();
        if (description != null) request.fields['description'] = description;
        if (sellerName != null) request.fields['seller_name'] = sellerName;
        if (sellerPhone != null) request.fields['seller_phone'] = sellerPhone;
        if (sellerLocation != null)
          request.fields['seller_location'] = sellerLocation;
        request.files
            .add(await http.MultipartFile.fromPath('image', imageFile.path));
        final sr = await request.send().timeout(const Duration(seconds: 30));
        return jsonDecode((await http.Response.fromStream(sr)).body);
      } else {
        final response = await http
            .post(
              Uri.parse('$baseUrl/market/'),
              headers: headers,
              body: jsonEncode({
                'name': name,
                'category': category,
                'price': price,
                'unit': unit,
                'quantity_available': quantityAvailable,
                if (description != null) 'description': description,
                if (sellerName != null) 'seller_name': sellerName,
                if (sellerPhone != null) 'seller_phone': sellerPhone,
                if (sellerLocation != null) 'seller_location': sellerLocation,
                if (imageUrl != null) 'image_url': imageUrl,
              }),
            )
            .timeout(const Duration(seconds: 15));
        return jsonDecode(response.body);
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> updateMarketItem({
    required int itemId,
    String? name,
    String? category,
    double? price,
    String? description,
    String? unit,
    int? quantityAvailable,
    String? sellerName,
    String? sellerPhone,
    String? sellerLocation,
    String? imageUrl,
    File? imageFile,
  }) async {
    try {
      final headers = await _getHeaders();
      if (imageFile != null) {
        var request = http.MultipartRequest(
            'PUT', Uri.parse('$baseUrl/market/$itemId'));
        request.headers.addAll(headers);
        if (name != null) request.fields['name'] = name;
        if (category != null) request.fields['category'] = category;
        if (price != null) request.fields['price'] = price.toString();
        if (description != null) request.fields['description'] = description;
        if (unit != null) request.fields['unit'] = unit;
        if (quantityAvailable != null)
          request.fields['quantity_available'] = quantityAvailable.toString();
        if (sellerName != null) request.fields['seller_name'] = sellerName;
        if (sellerPhone != null) request.fields['seller_phone'] = sellerPhone;
        if (sellerLocation != null)
          request.fields['seller_location'] = sellerLocation;
        request.files
            .add(await http.MultipartFile.fromPath('image', imageFile.path));
        final sr = await request.send().timeout(const Duration(seconds: 30));
        return jsonDecode((await http.Response.fromStream(sr)).body);
      } else {
        final response = await http
            .put(
              Uri.parse('$baseUrl/market/$itemId'),
              headers: headers,
              body: jsonEncode({
                if (name != null) 'name': name,
                if (category != null) 'category': category,
                if (price != null) 'price': price,
                if (description != null) 'description': description,
                if (unit != null) 'unit': unit,
                if (quantityAvailable != null)
                  'quantity_available': quantityAvailable,
                if (sellerName != null) 'seller_name': sellerName,
                if (sellerPhone != null) 'seller_phone': sellerPhone,
                if (sellerLocation != null) 'seller_location': sellerLocation,
                if (imageUrl != null) 'image_url': imageUrl,
              }),
            )
            .timeout(const Duration(seconds: 15));
        return jsonDecode(response.body);
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> deleteMarketItem(int itemId) async {
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl/market/$itemId'),
              headers: await _getHeaders())
          .timeout(const Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<int> getMarketItemsCount() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/market/count'),
              headers: await _getHeaders())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['count'] ?? data['total'] ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  // ─────────────────────────────────────────────────────────────
  // 👥 USER MANAGEMENT — ADMIN ONLY
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getAllUsers({
    String? search,
    String? role,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      String url = '$baseUrl/admin/users?page=$page&limit=$limit';
      if (search != null && search.isNotEmpty) {
        url += '&search=${Uri.encodeComponent(search)}';
      }
      if (role != null && role.isNotEmpty) {
        url += '&role=${Uri.encodeComponent(role)}';
      }
      final response = await http
          .get(Uri.parse(url), headers: await _getHeaders())
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200
          ? jsonDecode(response.body)
          : {'success': false, 'message': 'Failed to fetch users'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> updateUserRole({
    required String userId,
    required String newRole,
  }) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/admin/users/$userId/role'),
            headers: await _getHeaders(),
            body: jsonEncode({'role': newRole}),
          )
          .timeout(const Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<Map<String, dynamic>> deactivateUser(String userId) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/admin/users/$userId/deactivate'),
            headers: await _getHeaders(),
          )
          .timeout(const Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  Future<int> getUsersCount() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/admin/users/count'),
              headers: await _getHeaders())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['count'] ?? data['total'] ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  // ─────────────────────────────────────────────────────────────
  // 📊 DASHBOARD STATS — ADMIN OVERVIEW
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/admin/stats'),
              headers: await _getHeaders())
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'tips': await getTipsCount(),
          'diseases': await getDiseasesCount(),
          'market': await getMarketItemsCount(),
          'users': await getUsersCount(),
        };
      }
    } catch (e) {
      return {
        'tips': 0,
        'diseases': 0,
        'market': 0,
        'users': 0,
        'error': 'Connection error: $e',
      };
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 🔗 HELPER: Convert backend image URL to full CORS-safe URL
  // ─────────────────────────────────────────────────────────────

  String getFullImageUrl(String? relativeUrl) {
    if (relativeUrl == null || relativeUrl.isEmpty) return '';
    if (relativeUrl.startsWith('http')) return relativeUrl;

    if (kIsWeb) {
      if (relativeUrl.startsWith('/static/uploads/tips/')) {
        final filename = relativeUrl.split('/').last;
        return '$baseUrl/tips/images/$filename';
      }
      if (relativeUrl.startsWith('/static/uploads/diseases/')) {
        final filename = relativeUrl.split('/').last;
        return '$baseUrl/diseases/images/$filename';
      }
      if (relativeUrl.startsWith('/static/uploads/market/')) {
        final filename = relativeUrl.split('/').last;
        return '$baseUrl/market/images/$filename';
      }
    }

    final root = baseUrl.replaceFirst('/api', '');
    return '$root$relativeUrl';
  }
}