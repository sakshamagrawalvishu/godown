import 'package:flutter/foundation.dart';

/// Central API configuration.
///
/// Resolution order for [baseUrl] (single source of truth — all requests
/// go through `ApiClient` which reads this):
///   1. `--dart-define=API_BASE_URL=...` when explicitly passed (highest
///      priority, works in every build mode).
///   2. Release builds default to the Render HTTPS backend.
///   3. Debug/profile builds default to the Android-emulator loopback alias
///      `10.0.2.2` (plain HTTP is fine on the emulator; Android blocks
///      cleartext HTTP in release builds, so production MUST use HTTPS).
///
/// Release example (override still allowed, default already production):
///   `flutter build appbundle --release`
///   `flutter build appbundle --release --dart-define=API_BASE_URL=https://godown-backend-k4jc.onrender.com`
///
/// Local overrides without code changes:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000
class ApiConfig {
  static const String _dartDefineOverride = String.fromEnvironment(
    'API_BASE_URL',
  );

  static const String _devBaseUrl = 'http://10.0.2.2:5000';

  static const String _productionBaseUrl =
      'https://godown-backend-k4jc.onrender.com';

  static String get baseUrl {
    if (_dartDefineOverride.isNotEmpty) return _dartDefineOverride;
    if (kReleaseMode) return _productionBaseUrl;
    return _devBaseUrl;
  }

  static const Duration timeout = Duration(seconds: 15);

  // Auth — public register/login, protected /me.
  // (backend: src/routes/auth.routes.js)
  static const String register = '/api/auth/register';
  static const String login = '/api/auth/login';
  static const String me = '/api/auth/me';

  // Godowns — writes OWNER only, reads OWNER/STAFF, owner-scoped.
  // (backend: src/routes/godown.routes.js)
  static const String godowns = '/api/godowns';
  static String godownById(String id) => '/api/godowns/$id';

  // Inventory — writes OWNER only, reads OWNER/STAFF, scoped via godown.
  // (backend: src/routes/inventory.routes.js)
  static const String inventory = '/api/inventory';
  static String inventoryById(String id) => '/api/inventory/$id';

  // Staff management — OWNER only (backend enforces authorization).
  // (backend: src/routes/user.routes.js + user.controller.js)
  // POST /api/users {name,email,password} -> {user}
  // GET /api/users?role=STAFF -> {users}
  static const String users = '/api/users';
}
