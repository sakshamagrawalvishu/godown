/// Backend user shape: supports multi-tenant workspaces & 5 ERP roles.
class AppUser {
  final String id;
  final String name;
  final String businessName;
  final String mobile;
  final String email;
  final String role; // OWNER | MANAGER | GODOWN_INCHARGE | SALES | DELIVERY | STAFF
  final String? owner;
  final String? assignedGodownId;
  final String? assignedGodownName;
  final bool isActive;

  const AppUser({
    required this.id,
    required this.name,
    this.businessName = '',
    this.mobile = '',
    required this.email,
    required this.role,
    this.owner,
    this.assignedGodownId,
    this.assignedGodownName,
    this.isActive = true,
  });

  String get normalizedRole => role.toUpperCase();
  bool get isOwner => normalizedRole == 'OWNER';
  bool get canManage => normalizedRole == 'OWNER' || normalizedRole == 'MANAGER';
  bool get canEditStock =>
      const {'OWNER', 'MANAGER', 'GODOWN_INCHARGE', 'STAFF'}.contains(normalizedRole);
  bool get canCreateOrders =>
      const {'OWNER', 'MANAGER', 'SALES', 'STAFF'}.contains(normalizedRole);

  String get displayBusiness => businessName.isNotEmpty ? businessName : 'Godown ERP';

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final g = json['assignedGodown'];
    String? gId;
    String? gName;
    if (g is String && g.isNotEmpty) {
      gId = g;
    } else if (g is Map) {
      gId = (g['id'] ?? g['_id'])?.toString();
      gName = g['name']?.toString();
    }
    return AppUser(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      businessName: (json['businessName'] ?? '').toString(),
      mobile: (json['mobile'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'STAFF').toString().toUpperCase(),
      owner: json['owner']?.toString(),
      assignedGodownId: gId,
      assignedGodownName: gName,
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
    );
  }
}
