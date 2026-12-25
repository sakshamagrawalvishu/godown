class Godown {
  final String id;
  final String name;
  final String location;
  final double capacity;
  final String? ownerId;
  final int itemCount;
  final double totalQuantity;
  final double stockValue;
  final int utilizationPercent;
  final int lowStockCount;

  const Godown({
    required this.id,
    required this.name,
    required this.location,
    required this.capacity,
    this.ownerId,
    this.itemCount = 0,
    this.totalQuantity = 0,
    this.stockValue = 0,
    this.utilizationPercent = 0,
    this.lowStockCount = 0,
  });

  factory Godown.fromJson(Map<String, dynamic> json) {
    final owner = json['owner'];
    String? ownerId;
    if (owner is String) {
      ownerId = owner;
    } else if (owner is Map && owner['_id'] != null) {
      ownerId = owner['_id'].toString();
    }
    return Godown(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      capacity: (json['capacity'] is num) ? (json['capacity'] as num).toDouble() : 0,
      ownerId: ownerId,
      itemCount: (json['itemCount'] is num) ? (json['itemCount'] as num).toInt() : 0,
      totalQuantity: (json['totalQuantity'] is num) ? (json['totalQuantity'] as num).toDouble() : 0,
      stockValue: (json['stockValue'] is num) ? (json['stockValue'] as num).toDouble() : 0,
      utilizationPercent:
          (json['utilizationPercent'] is num) ? (json['utilizationPercent'] as num).toInt() : 0,
      lowStockCount: (json['lowStockCount'] is num) ? (json['lowStockCount'] as num).toInt() : 0,
    );
  }
}
