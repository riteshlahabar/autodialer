// lib/data/services/auth_service.dart
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/models/login_request.dart';
import 'api_service.dart';

class AuthService {
  AuthService(this._api);

  final ApiService _api;

  String? _token;
  int? _userId;

  bool _logoutSuppressed = false;
  DateTime? _suppressUntil;

  // Expose the shared Dio from ApiService
  Dio get http => _api.http;
  int? get currentUserId => _userId;
  String? get token => _token;

  bool get logoutSuppressed =>
      _logoutSuppressed &&
      (_suppressUntil == null || DateTime.now().isBefore(_suppressUntil!));

  void suppressLogout({Duration? grace}) {
    _logoutSuppressed = true;
    _suppressUntil = grace == null ? null : DateTime.now().add(grace);
  }

  void resumeLogout() {
    _logoutSuppressed = false;
    _suppressUntil = null;
  }

  Future<void> signOutSafely() async {
    if (logoutSuppressed) return;
    await signOut();
  }

  Future<void> signOut() async {
    try {
      if (_token != null && _token!.isNotEmpty) {
        await http.post('/auth/logout');
      }
    } catch (_) {
      // Best-effort server logout; always clear local session.
    }

    final sp = await SharedPreferences.getInstance();
    await sp.remove('token');
    await sp.remove('user_id');
    _token = null;
    _userId = null;
    _api.setToken(null); // clear Authorization on the shared Dio
  }

  Future<void> _saveSession(String token, int userId) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('token', token);
    await sp.setInt('user_id', userId);
  }

  Future<void> loadSession() async {
    final sp = await SharedPreferences.getInstance();
    _token = sp.getString('token');
    _userId = sp.getInt('user_id');
    _api.setToken(_token); // apply persisted token to shared Dio
  }

  Future<bool> login(LoginRequest req) async {
    try {
      final res = await http.post('/auth/login', data: req.toJson());
      if (res.statusCode == 200 && res.data != null) {
        final token = res.data['token'] as String;
        final user = res.data['user'] as Map<String, dynamic>;         
        _token = token;
        _userId = (user['id'] as num).toInt();
        _api.setToken(token); // update Authorization on the shared Dio
        await _saveSession(token, _userId!);
        return true;
      }
      throw Exception('HTTP ${res.statusCode}');
    } on DioException catch (e) {
      final data = e.response?.data;
      final serverMsg = (data is Map && data['message'] is String)
          ? data['message'] as String
          : null;
      throw Exception(serverMsg ?? e.message ?? 'Network error');
    }
  }

  Future<Map<String, dynamic>> fetchProfile() async {
    try {
      final res = await http.get('/auth/profile');
      if (res.statusCode == 200 && res.data is Map) {
        final body = Map<String, dynamic>.from(res.data as Map);
        final user = body['user'] is Map
            ? Map<String, dynamic>.from(body['user'] as Map)
            : body;

        return {
          'id': user['id'],
          'name': (user['name'] ?? '').toString(),
          'email': (user['email'] ?? '').toString(),
          'mobile_number': (user['mobile_number'] ?? '').toString(),
        };
      }
      throw Exception('Failed to fetch profile');
    } on DioException catch (e) {
      final data = e.response?.data;
      final serverMsg = (data is Map && data['message'] is String)
          ? data['message'] as String
          : null;
      throw Exception(serverMsg ?? e.message ?? 'Failed to fetch profile');
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String email,
    required String mobileNumber,
  }) async {
    try {
      final res = await http.put(
        '/auth/profile',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'mobile_number': mobileNumber.trim(),
        },
      );

      if (res.statusCode == 200 && res.data is Map) {
        final body = Map<String, dynamic>.from(res.data as Map);
        final user = body['user'] is Map
            ? Map<String, dynamic>.from(body['user'] as Map)
            : body;

        return {
          'id': user['id'],
          'name': (user['name'] ?? '').toString(),
          'email': (user['email'] ?? '').toString(),
          'mobile_number': (user['mobile_number'] ?? '').toString(),
        };
      }
      throw Exception('Failed to update profile');
    } on DioException catch (e) {
      final data = e.response?.data;
      final serverMsg = (data is Map && data['message'] is String)
          ? data['message'] as String
          : null;
      throw Exception(serverMsg ?? e.message ?? 'Failed to update profile');
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final res = await http.post(
        '/auth/change-password',
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirmation': confirmPassword,
        },
      );

      if (res.statusCode != 200) {
        throw Exception('Failed to change password');
      }
    } on DioException catch (e) {
      final data = e.response?.data;
      final serverMsg = (data is Map && data['message'] is String)
          ? data['message'] as String
          : null;
      throw Exception(serverMsg ?? e.message ?? 'Failed to change password');
    }
  }

  // Optional refresh (return false if not implemented)
  Future<bool> tryRefresh() async {
    // If your backend supports refresh, implement here and then call:
    // _token = newToken; _api.setToken(newToken); await _saveSession(newToken, _userId!);
    return false;
  }
}
