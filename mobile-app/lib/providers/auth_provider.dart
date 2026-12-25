import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/auth_storage.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthStorage _storage;
  late final ApiClient apiClient;
  late final AuthService _service;

  AuthStatus status = AuthStatus.checking;
  AppUser? user;
  String? _token;
  String? errorMessage;
  bool busy = false;

  AuthProvider({AuthStorage? storage, ApiClient? apiClient, AuthService? authService})
      : _storage = storage ?? AuthStorage() {
    this.apiClient =
        apiClient ?? ApiClient(tokenProvider: () async => _token ?? await _storage.readToken());
    _service = authService ?? AuthService(this.apiClient);
  }

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isOwner => user?.isOwner ?? false;
  bool get canManage => user?.canManage ?? false;
  bool get canEditStock => user?.canEditStock ?? false;
  bool get canCreateOrders => user?.canCreateOrders ?? false;

  Future<void> bootstrap() async {
    status = AuthStatus.checking;
    notifyListeners();
    try {
      final stored = await _storage.readToken();
      if (stored == null || stored.isEmpty) {
        status = AuthStatus.unauthenticated;
      } else {
        _token = stored;
        user = await _service.me();
        status = AuthStatus.authenticated;
      }
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _storage.clearToken();
        _token = null;
        user = null;
      }
      status = AuthStatus.unauthenticated;
      errorMessage = e.displayMessage;
    } catch (_) {
      status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result = await _service.login(email: email.trim(), password: password);
      _token = result.token;
      user = result.user;
      await _storage.writeToken(result.token);
      status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (e) {
      errorMessage = e.displayMessage;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Open signup: creates a new isolated business workspace owned by this user.
  Future<bool> register({
    required String businessName,
    required String name,
    required String email,
    required String password,
    String mobile = '',
  }) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result = await _service.register(
        businessName: businessName.trim(),
        name: name.trim(),
        email: email.trim(),
        password: password,
        mobile: mobile.trim(),
      );
      _token = result.token;
      user = result.user;
      await _storage.writeToken(result.token);
      status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (e) {
      errorMessage = e.displayMessage;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> requestPasswordReset({required String email}) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      return await _service.forgotPassword(email: email.trim());
    } on ApiException catch (e) {
      errorMessage = e.displayMessage;
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      return await _service.resetPassword(
        email: email.trim(),
        otp: otp.trim(),
        newPassword: newPassword,
      );
    } on ApiException catch (e) {
      errorMessage = e.displayMessage;
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _storage.clearToken();
    _token = null;
    user = null;
    errorMessage = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> handleUnauthorized() => logout();
}
