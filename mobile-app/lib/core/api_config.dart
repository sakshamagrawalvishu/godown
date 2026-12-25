import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _dartDefineOverride = String.fromEnvironment('API_BASE_URL');
  static const String _devBaseUrl = 'http://10.0.2.2:5000';
  static const String _productionBaseUrl = 'https://godown-backend-k4jc.onrender.com';

  static String get baseUrl {
    if (_dartDefineOverride.isNotEmpty) return _dartDefineOverride;
    if (kReleaseMode) return _productionBaseUrl;
    return _devBaseUrl;
  }

  // Render free-tier cold starts can take 25-40s.
  static const Duration timeout = Duration(seconds: 45);

  static const String register = '/api/auth/register';
  static const String login = '/api/auth/login';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';
  static const String me = '/api/auth/me';

  static const String dashboard = '/api/dashboard';

  static const String godowns = '/api/godowns';
  static String godownById(String id) => '/api/godowns/$id';

  static const String inventory = '/api/inventory';
  static String inventoryById(String id) => '/api/inventory/$id';
  static String inventoryAdjust(String id) => '/api/inventory/$id/adjust';

  static const String users = '/api/users';
  static String userById(String id) => '/api/users/$id';

  static const String inward = '/api/inward';
  static String inwardReceive(String id) => '/api/inward/$id/receive';

  static const String orders = '/api/orders';
  static String orderStatus(String id) => '/api/orders/$id/status';

  static const String transfers = '/api/transfers';
  static String transferReceive(String id) => '/api/transfers/$id/receive';
  static String transferCancel(String id) => '/api/transfers/$id/cancel';

  static const String purchases = '/api/purchases';
  static String purchaseApprove(String id) => '/api/purchases/$id/approve';
  static String purchaseReject(String id) => '/api/purchases/$id/reject';

  static const String accounts = '/api/accounts';
  static String accountById(String id) => '/api/accounts/$id';
}
