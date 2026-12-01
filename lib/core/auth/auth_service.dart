import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';

class AdminUserModel {
  final int id;
  final String fullName;
  final String email;
  final String role;
  final String status;
  final String? phone;
  final String? profileImageUrl;

  const AdminUserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
    this.phone,
    this.profileImageUrl,
  });

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    return AdminUserModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: (json['full_name'] ?? json['fullName'] ?? json['name'] ?? 'Admin').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'admin').toString(),
      status: (json['status'] ?? 'active').toString(),
      phone: json['phone']?.toString(),
      profileImageUrl: (json['profile_image_url'] ?? json['profileImageUrl'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'role': role,
        'status': status,
        'phone': phone,
        'profile_image_url': profileImageUrl,
      };
}

enum LoginNextStep { authenticated, otpMethodRequired, emailNotVerified }

class LoginStepResult {
  final LoginNextStep nextStep;
  final String email;

  const LoginStepResult({required this.nextStep, required this.email});
}

class AuthController extends ChangeNotifier {
  AuthController._() {
    ApiClient.instance.onRefreshToken = refreshSession;
    ApiClient.instance.onUnauthorized = clearSession;
  }

  static final AuthController instance = AuthController._();
  static const _userStorageKey = 'mb_admin_user';

  bool _initializing = true;
  AdminUserModel? _user;
  String? _accessToken;
  Future<String?>? _refreshFuture;

  bool get isInitializing => _initializing;
  bool get isAuthenticated => _user != null && _accessToken != null && _accessToken!.isNotEmpty;
  AdminUserModel? get user => _user;
  String? get accessToken => _accessToken;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawUser = prefs.getString(_userStorageKey);
      if (rawUser != null && rawUser.isNotEmpty) {
        final decoded = jsonDecode(rawUser);
        if (decoded is Map<String, dynamic>) {
          _user = AdminUserModel.fromJson(decoded);
          ApiClient.instance.setAuthCredentials(adminUserId: _user?.id);
        }
      }
      // Attempt silent refresh from httpOnly cookie
      await refreshSession();
    } catch (_) {
      // Ignore network errors on cold start
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<LoginStepResult> login({required String email, required String password}) async {
    final cleanEmail = email.trim().toLowerCase();
    final res = await ApiClient.instance.dio.post(
      '/auth/login',
      data: {'email': cleanEmail, 'password': password},
    );
    final json = ApiClient.unwrapMap(res);
    final data = (json['data'] as Map<String, dynamic>?) ?? json;

    final isAdmin = data['isAdmin'] == true ||
        ['admin', 'super_admin'].contains((data['user']?['role'] ?? '').toString().toLowerCase());
    if (!isAdmin) {
      throw ApiException('Access denied: Administrator privileges required.', statusCode: 403);
    }

    final token = (data['accessToken'] ??
            data['session']?['access_token'] ??
            json['accessToken'] ??
            '')
        .toString();
    final userMap = data['user'] as Map<String, dynamic>?;
    if (token.isNotEmpty && userMap != null) {
      await _saveSession(token: token, user: AdminUserModel.fromJson(userMap));
      return LoginStepResult(nextStep: LoginNextStep.authenticated, email: cleanEmail);
    }

    if (data['emailNotVerified'] == true) {
      return LoginStepResult(nextStep: LoginNextStep.emailNotVerified, email: cleanEmail);
    }

    if (data['otpMethodRequired'] == true) {
      return LoginStepResult(nextStep: LoginNextStep.otpMethodRequired, email: cleanEmail);
    }

    throw ApiException('Unexpected server response during login.');
  }

  Future<void> sendLoginEmailOtp(String email) async {
    final res = await ApiClient.instance.dio.post('/auth/login/send-email-otp', data: {'email': email.trim().toLowerCase()});
    ApiClient.unwrapMap(res);
  }

  Future<void> sendLoginMobileOtp(String email) async {
    final res = await ApiClient.instance.dio.post('/auth/login/send-mobile-otp', data: {'email': email.trim().toLowerCase()});
    ApiClient.unwrapMap(res);
  }

  Future<void> sendLoginVerifyOtp(String email) async {
    final res = await ApiClient.instance.dio.post('/auth/login/send-verify-otp', data: {'email': email.trim().toLowerCase()});
    ApiClient.unwrapMap(res);
  }

  Future<void> verifyLoginOtp({
    required String email,
    required String otp,
    bool isEmailVerify = false,
  }) async {
    final endpoint = isEmailVerify ? '/auth/login/verify-email' : '/auth/login/verify-otp';
    final res = await ApiClient.instance.dio.post(
      endpoint,
      data: {'email': email.trim().toLowerCase(), 'otp': otp.trim()},
    );
    final json = ApiClient.unwrapMap(res);
    final data = (json['data'] as Map<String, dynamic>?) ?? json;

    final isAdmin = data['isAdmin'] == true ||
        ['admin', 'super_admin'].contains((data['user']?['role'] ?? '').toString().toLowerCase());
    if (!isAdmin) {
      throw ApiException('Access denied: Administrator privileges required.', statusCode: 403);
    }

    final token = (data['accessToken'] ??
            data['session']?['access_token'] ??
            json['accessToken'] ??
            '')
        .toString();
    final userMap = data['user'] as Map<String, dynamic>?;
    if (token.isEmpty || userMap == null) {
      throw ApiException('Invalid session returned after OTP verification.');
    }

    await _saveSession(token: token, user: AdminUserModel.fromJson(userMap));
  }

  Future<String?> refreshSession() {
    if (_refreshFuture != null) return _refreshFuture!;
    _refreshFuture = _doRefresh().whenComplete(() => _refreshFuture = null);
    return _refreshFuture!;
  }

  Future<String?> _doRefresh() async {
    try {
      final res = await ApiClient.instance.dio.post('/auth/refresh');
      if (res.statusCode == 200 && res.data is Map<String, dynamic>) {
        final body = res.data as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>? ?? {};
        final newToken = (data['accessToken'] ?? data['session']?['access_token'] ?? '').toString();
        if (newToken.isNotEmpty) {
          _accessToken = newToken;
          if (data['user'] is Map<String, dynamic>) {
            _user = AdminUserModel.fromJson(data['user'] as Map<String, dynamic>);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_userStorageKey, jsonEncode(_user!.toJson()));
          }
          ApiClient.instance.setAuthCredentials(accessToken: _accessToken, adminUserId: _user?.id);
          notifyListeners();
          return newToken;
        }
      } else if (res.data is Map<String, dynamic>) {
        final code = res.data['code']?.toString();
        if (code == 'INVALID_TOKEN' || code == 'REPLAY_ATTACK_DETECTED' || code == 'FORBIDDEN' || res.statusCode == 401) {
          await clearSession();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveSession({required String token, required AdminUserModel user}) async {
    _accessToken = token;
    _user = user;
    ApiClient.instance.setAuthCredentials(accessToken: token, adminUserId: user.id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userStorageKey, jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _user = null;
    ApiClient.instance.setAuthCredentials(accessToken: null, adminUserId: null);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userStorageKey);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await ApiClient.instance.dio.post('/auth/logout');
    } catch (_) {}
    await clearSession();
  }

  // Forgot Password + OTP Endpoints
  Future<void> sendResetOtp(String email) async {
    final res = await ApiClient.instance.dio.post('/auth/send-reset-otp', data: {'email': email.trim()});
    ApiClient.unwrapMap(res);
  }

  Future<String> verifyResetOtp({required String email, required String otp}) async {
    final res = await ApiClient.instance.dio.post('/auth/verify-reset-otp', data: {'email': email.trim(), 'otp': otp.trim()});
    final json = ApiClient.unwrapMap(res);
    return (json['data']?['resetToken'] ?? json['resetToken'] ?? '').toString();
  }

  Future<void> resetPassword({required String email, required String resetToken, required String newPassword}) async {
    final res = await ApiClient.instance.dio.post('/auth/reset-password', data: {
      'email': email.trim(),
      'resetToken': resetToken,
      'newPassword': newPassword,
    });
    ApiClient.unwrapMap(res);
  }
}
