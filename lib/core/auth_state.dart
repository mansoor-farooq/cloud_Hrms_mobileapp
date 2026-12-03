import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

import 'api_client.dart';
import 'models/models.dart';
import 'secure_storage.dart';

/// Holds the logged-in session: the JWT plus the employee_id/company_id
/// claims decoded out of it (AuthController's LoginResponse only returns
/// AccessToken+ExpiresAt — every "my X" list endpoint on the server expects
/// the CALLER to supply employeeId as a query/route param, so the app reads
/// it once here, right after login, and reuses it everywhere else).
class AuthState extends ChangeNotifier {
  AuthState(this._api);
  final ApiClient _api;

  bool _isLoggedIn = false;
  String? employeeId;
  String? companyId;
  String? userId;
  bool _restoring = true;

  bool get isLoggedIn => _isLoggedIn;
  bool get isRestoring => _restoring;

  /// The mobile API requires employeeId for employee-scoped GETs. Keep a
  /// readable failure here instead of letting every screen crash with a null
  /// check operator when an account is not linked to an employee profile.
  String get requiredEmployeeId {
    final id = employeeId;
    if (id == null || id.isEmpty) {
      throw ApiException(
        'This login is not linked to an employee profile. Ask the backend administrator to check the employee_id claim.',
      );
    }
    return id;
  }

  /// Call once at app startup — restores a previous session from secure
  /// storage if the token hasn't expired yet.
  Future<void> restore() async {
    try {
      final token = await SecureStorage.readToken();
      final expiry = await SecureStorage.readExpiry();
      if (token != null && expiry != null && expiry.isAfter(DateTime.now())) {
        _applyClaims(token);
        _isLoggedIn = true;
      } else {
        await SecureStorage.clear();
      }
    } catch (_) {
      // A malformed token or damaged expiry must never prevent the login
      // screen from opening after a cold start.
      await SecureStorage.clear();
      _isLoggedIn = false;
      employeeId = null;
      companyId = null;
      userId = null;
    }
    _restoring = false;
    notifyListeners();
  }

  void _applyClaims(String token) {
    final claims = JwtDecoder.decode(token);
    employeeId = _claimString(claims, const [
      'employee_id',
      'employeeId',
      'EmployeeId',
      'employeeID',
    ]);
    companyId = _claimString(claims, const [
      'company_id',
      'companyId',
      'CompanyId',
      'companyID',
    ]);
    userId = _claimString(claims, const [
      'sub',
      'nameid',
      'user_id',
      'userId',
    ]);
  }

  String? _claimString(Map<String, dynamic> claims, List<String> names) {
    for (final name in names) {
      final value = claims[name];
      if (value != null && value.toString().isNotEmpty) return value.toString();
    }
    return null;
  }

  Future<void> login(String email, String password) async {
    try {
      final res = await _api.dio.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );
      final login = LoginResponse.fromJson(res.data as Map<String, dynamic>);
      await SecureStorage.saveToken(login.accessToken, login.expiresAt);
      _applyClaims(login.accessToken);
      _isLoggedIn = true;
      notifyListeners();
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<void> logout() async {
    await SecureStorage.clear();
    _isLoggedIn = false;
    employeeId = null;
    companyId = null;
    userId = null;
    notifyListeners();
  }
}
