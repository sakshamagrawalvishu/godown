class InwardEntry {
  final String id;
  final String code;
  final String supplier;
  final String product;
  final double quantity;
  final String unit;
  final double unitCost;
  final double totalValue;
  final String godownId;
  final String godownName;
  final String vehicle;
  final String status;
  final DateTime? createdAt;

  const InwardEntry({
    required this.id,
    required this.code,
    required this.supplier,
    required this.product,
    required this.quantity,
    required this.unit,
    required this.unitCost,
    required this.totalValue,
    required this.godownId,
    required this.godownName,
    required this.vehicle,
    required this.status,
    this.createdAt,
  });

  factory InwardEntry.fromJson(Map<String, dynamic> j) {
    final g = j['godown'];
    return InwardEntry(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      code: (j['code'] ?? '').toString(),
      supplier: (j['supplier'] ?? '').toString(),
      product: (j['product'] ?? '').toString(),
      quantity: (j['quantity'] is num) ? (j['quantity'] as num).toDouble() : 0,
      unit: (j['unit'] ?? '').toString(),
      unitCost: (j['unitCost'] is num) ? (j['unitCost'] as num).toDouble() : 0,
      totalValue: (j['totalValue'] is num) ? (j['totalValue'] as num).toDouble() : 0,
      godownId: g is Map ? (g['_id'] ?? '').toString() : (g ?? '').toString(),
      godownName: g is Map ? (g['name'] ?? '').toString() : '',
      vehicle: (j['vehicle'] ?? '').toString(),
      status: (j['status'] ?? 'received').toString(),
      createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt'].toString()) : null,
    );
  }
}

class SalesOrder {
  final String id;
  final String code;
  final String customer;
  final String customerPhone;
  final String deliveryAddress;
  final String product;
  final double quantity;
  final String unit;
  final double unitPrice;
  final double totalValue;
  final String godownId;
  final String godownName;
  final String status;
  final String timeSlot;
  final DateTime? createdAt;

  const SalesOrder({
    required this.id,
    required this.code,
    required this.customer,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.product,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.totalValue,
    required this.godownId,
    required this.godownName,
    required this.status,
    required this.timeSlot,
    this.createdAt,
  });

  factory SalesOrder.fromJson(Map<String, dynamic> j) {
    final g = j['godown'];
    return SalesOrder(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      code: (j['code'] ?? '').toString(),
      customer: (j['customer'] ?? '').toString(),
      customerPhone: (j['customerPhone'] ?? '').toString(),
      deliveryAddress: (j['deliveryAddress'] ?? '').toString(),
      product: (j['product'] ?? '').toString(),
      quantity: (j['quantity'] is num) ? (j['quantity'] as num).toDouble() : 0,
      unit: (j['unit'] ?? '').toString(),
      unitPrice: (j['unitPrice'] is num) ? (j['unitPrice'] as num).toDouble() : 0,
      totalValue: (j['totalValue'] is num) ? (j['totalValue'] as num).toDouble() : 0,
      godownId: g is Map ? (g['_id'] ?? '').toString() : (g ?? '').toString(),
      godownName: g is Map ? (g['name'] ?? '').toString() : '',
      status: (j['status'] ?? 'pending').toString(),
      timeSlot: (j['timeSlot'] ?? '').toString(),
      createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt'].toString()) : null,
    );
  }
}

class StockTransfer {
  final String id;
  final String code;
  final String fromGodownName;
  final String toGodownName;
  final String product;
  final double quantity;
  final String unit;
  final String driver;
  final String vehicle;
  final String status;
  final DateTime? createdAt;

  const StockTransfer({
    required this.id,
    required this.code,
    required this.fromGodownName,
    required this.toGodownName,
    required this.product,
    required this.quantity,
    required this.unit,
    required this.driver,
    required this.vehicle,
    required this.status,
    this.createdAt,
  });

  factory StockTransfer.fromJson(Map<String, dynamic> j) {
    final from = j['fromGodown'];
    final to = j['toGodown'];
    return StockTransfer(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      code: (j['code'] ?? '').toString(),
      fromGodownName: from is Map ? (from['name'] ?? '').toString() : '',
      toGodownName: to is Map ? (to['name'] ?? '').toString() : '',
      product: (j['product'] ?? '').toString(),
      quantity: (j['quantity'] is num) ? (j['quantity'] as num).toDouble() : 0,
      unit: (j['unit'] ?? '').toString(),
      driver: (j['driver'] ?? '').toString(),
      vehicle: (j['vehicle'] ?? '').toString(),
      status: (j['status'] ?? 'in-transit').toString(),
      createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt'].toString()) : null,
    );
  }
}

class PurchaseOrder {
  final String id;
  final String code;
  final String supplier;
  final String product;
  final double quantity;
  final String unit;
  final double estimatedValue;
  final String godownName;
  final String requestedByName;
  final String status;
  final DateTime? createdAt;

  const PurchaseOrder({
    required this.id,
    required this.code,
    required this.supplier,
    required this.product,
    required this.quantity,
    required this.unit,
    required this.estimatedValue,
    required this.godownName,
    required this.requestedByName,
    required this.status,
    this.createdAt,
  });

  factory PurchaseOrder.fromJson(Map<String, dynamic> j) {
    final g = j['godown'];
    final r = j['requestedBy'];
    return PurchaseOrder(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      code: (j['code'] ?? '').toString(),
      supplier: (j['supplier'] ?? '').toString(),
      product: (j['product'] ?? '').toString(),
      quantity: (j['quantity'] is num) ? (j['quantity'] as num).toDouble() : 0,
      unit: (j['unit'] ?? '').toString(),
      estimatedValue:
          (j['estimatedValue'] is num) ? (j['estimatedValue'] as num).toDouble() : 0,
      godownName: g is Map ? (g['name'] ?? '').toString() : '',
      requestedByName: r is Map ? (r['name'] ?? '').toString() : '',
      status: (j['status'] ?? 'pending').toString(),
      createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt'].toString()) : null,
    );
  }
}

class LedgerEntry {
  final String id;
  final String type; // receivable | payable | expense | cash | bank
  final String partyName;
  final double amount;
  final double paidAmount;
  final DateTime? dueDate;
  final String notes;
  final String status;

  const LedgerEntry({
    required this.id,
    required this.type,
    required this.partyName,
    required this.amount,
    required this.paidAmount,
    this.dueDate,
    required this.notes,
    required this.status,
  });

  double get outstanding => (amount - paidAmount).clamp(0, double.infinity);

  factory LedgerEntry.fromJson(Map<String, dynamic> j) {
    return LedgerEntry(
      id: (j['_id'] ?? j['id'] ?? '').toString(),
      type: (j['type'] ?? '').toString(),
      partyName: (j['partyName'] ?? '').toString(),
      amount: (j['amount'] is num) ? (j['amount'] as num).toDouble() : 0,
      paidAmount: (j['paidAmount'] is num) ? (j['paidAmount'] as num).toDouble() : 0,
      dueDate: j['dueDate'] != null ? DateTime.tryParse(j['dueDate'].toString()) : null,
      notes: (j['notes'] ?? '').toString(),
      status: (j['status'] ?? 'pending').toString(),
    );
  }
}

class DashboardData {
  final Map<String, dynamic> kpis;
  final List<Map<String, dynamic>> godownSummary;
  final List<Map<String, dynamic>> lowStockAlerts;
  final List<Map<String, dynamic>> deadInventoryAlerts;
  final List<Map<String, dynamic>> productProfits;
  final List<Map<String, dynamic>> godownProfits;
  final List<Map<String, dynamic>> recentActivity;

  const DashboardData({
    required this.kpis,
    required this.godownSummary,
    required this.lowStockAlerts,
    required this.deadInventoryAlerts,
    required this.productProfits,
    required this.godownProfits,
    required this.recentActivity,
  });

  double kpiDouble(String key) => (kpis[key] is num) ? (kpis[key] as num).toDouble() : 0;
  int kpiInt(String key) => (kpis[key] is num) ? (kpis[key] as num).toInt() : 0;

  factory DashboardData.fromJson(Map<String, dynamic> d) {
    List<Map<String, dynamic>> mapList(dynamic raw) =>
        (raw is List ? raw : const []).whereType<Map<String, dynamic>>().toList();
    return DashboardData(
      kpis: (d['kpis'] as Map<String, dynamic>?) ?? {},
      godownSummary: mapList(d['godownSummary']),
      lowStockAlerts: mapList(d['lowStockAlerts']),
      deadInventoryAlerts: mapList(d['deadInventoryAlerts']),
      productProfits: mapList(d['productProfits']),
      godownProfits: mapList(d['godownProfits']),
      recentActivity: mapList(d['recentActivity']),
    );
  }
}
