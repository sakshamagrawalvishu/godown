import '../core/api_client.dart';
import '../core/api_config.dart';
import '../models/app_user.dart';

class AuthService {
  final ApiClient _api;
  AuthService(this._api);

  /// Open multi-tenant signup: creates a brand-new OWNER workspace.
  Future<({String token, AppUser user})> register({
    required String businessName,
    required String name,
    required String email,
    required String password,
    String mobile = '',
  }) async {
    final json = await _api.post(ApiConfig.register, {
      'businessName': businessName,
      'name': name,
      'email': email,
      'password': password,
      'mobile': mobile,
    });
    return _parseAuth(json);
  }

  Future<({String token, AppUser user})> login({
    required String email,
    required String password,
  }) async {
    final json = await _api.post(ApiConfig.login, {
      'email': email,
      'password': password,
    });
    return _parseAuth(json);
  }

  Future<String> forgotPassword({required String email}) async {
    final json = await _api.post(ApiConfig.forgotPassword, {'email': email});
    return (json['message'] ?? 'Reset code sent if the account exists.').toString();
  }

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final json = await _api.post(ApiConfig.resetPassword, {
      'email': email,
      'otp': otp,
      'newPassword': newPassword,
    });
    return (json['message'] ?? 'Password reset successfully.').toString();
  }

  Future<AppUser> me() async {
    final json = await _api.get(ApiConfig.me);
    final data = json['data'] as Map<String, dynamic>? ?? {};
    return AppUser.fromJson(data['user'] as Map<String, dynamic>? ?? {});
  }

  ({String token, AppUser user}) _parseAuth(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final token = (data['token'] ?? '').toString();
    final user = AppUser.fromJson(data['user'] as Map<String, dynamic>? ?? {});
    if (token.isEmpty || user.id.isEmpty) {
      throw StateError('Malformed auth response from server.');
    }
    return (token: token, user: user);
  }
}
