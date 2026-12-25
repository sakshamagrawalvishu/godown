import '../core/api_client.dart';
import '../core/api_config.dart';
import '../models/app_user.dart';

class StaffService {
  final ApiClient _api;
  StaffService(this._api);

  Future<AppUser> createStaff({
    required String name,
    required String email,
    required String password,
    required String role,
    String mobile = '',
    String? assignedGodownId,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
      'role': role,
      'mobile': mobile,
    };
    if (assignedGodownId != null && assignedGodownId.isNotEmpty) {
      body['assignedGodown'] = assignedGodownId;
    }
    final json = await _api.post(ApiConfig.users, body);
    final data = json['data'] as Map<String, dynamic>? ?? {};
    return AppUser.fromJson(data['user'] as Map<String, dynamic>? ?? {});
  }

  Future<List<AppUser>> getStaff() async {
    final json = await _api.get(ApiConfig.users);
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final list = data['users'] as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(AppUser.fromJson).toList();
  }

  Future<AppUser> updateStaff(
    String id, {
    String? name,
    String? mobile,
    String? role,
    String? assignedGodownId,
    bool? isActive,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (mobile != null) body['mobile'] = mobile;
    if (role != null) body['role'] = role;
    if (assignedGodownId != null) body['assignedGodown'] = assignedGodownId;
    if (isActive != null) body['isActive'] = isActive;
    final json = await _api.put(ApiConfig.userById(id), body);
    final data = json['data'] as Map<String, dynamic>? ?? {};
    return AppUser.fromJson(data['user'] as Map<String, dynamic>? ?? {});
  }

  Future<void> deleteStaff(String id) async {
    await _api.delete(ApiConfig.userById(id));
  }
}
