class InventoryItem {
  final String id;
  final String itemName;
  final double quantity;
  final String unit;
  final double minStock;
  final double unitPrice;
  final double costPrice;
  final DateTime? lastMovedAt;
  final String godownId;
  final String? godownName;

  const InventoryItem({
    required this.id,
    required this.itemName,
    required this.quantity,
    required this.unit,
    this.minStock = 0,
    this.unitPrice = 0,
    this.costPrice = 0,
    this.lastMovedAt,
    required this.godownId,
    this.godownName,
  });

  bool get isLowStock => minStock > 0 && quantity <= minStock;
  bool get isDeadStock =>
      quantity > 0 &&
      lastMovedAt != null &&
      DateTime.now().difference(lastMovedAt!).inDays >= 30;
  double get stockValue => quantity * unitPrice;

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    final godown = json['godown'];
    String godownId = '';
    String? godownName;
    if (godown is String) {
      godownId = godown;
    } else if (godown is Map) {
      godownId = (godown['_id'] ?? godown['id'] ?? '').toString();
      godownName = godown['name']?.toString();
    }
    return InventoryItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      itemName: (json['itemName'] ?? '').toString(),
      quantity: (json['quantity'] is num) ? (json['quantity'] as num).toDouble() : 0,
      unit: (json['unit'] ?? '').toString(),
      minStock: (json['minStock'] is num) ? (json['minStock'] as num).toDouble() : 0,
      unitPrice: (json['unitPrice'] is num) ? (json['unitPrice'] as num).toDouble() : 0,
      costPrice: (json['costPrice'] is num) ? (json['costPrice'] as num).toDouble() : 0,
      lastMovedAt: json['lastMovedAt'] != null ? DateTime.tryParse(json['lastMovedAt'].toString()) : null,
      godownId: godownId,
      godownName: godownName,
    );
  }
}
