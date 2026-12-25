import '../core/api_client.dart';
import '../core/api_config.dart';
import '../models/erp_models.dart';

class ErpService {
  final ApiClient _api;
  ErpService(this._api);

  Future<DashboardData> getDashboard() async {
    final json = await _api.get(ApiConfig.dashboard);
    return DashboardData.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  // ---- Stock Inward ----
  Future<List<InwardEntry>> listInward() async {
    final json = await _api.get(ApiConfig.inward);
    final list = (json['data'] as Map<String, dynamic>?)?['entries'] as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(InwardEntry.fromJson).toList();
  }

  Future<InwardEntry> createInward({
    required String supplier,
    required String product,
    required double quantity,
    required String unit,
    required String godownId,
    String vehicle = '',
    double unitCost = 0,
    String status = 'received',
  }) async {
    final json = await _api.post(ApiConfig.inward, {
      'supplier': supplier,
      'product': product,
      'quantity': quantity,
      'unit': unit,
      'godown': godownId,
      'vehicle': vehicle,
      'unitCost': unitCost,
      'status': status,
    });
    return InwardEntry.fromJson(
      ((json['data'] as Map<String, dynamic>?)?['entry'] as Map<String, dynamic>?) ?? {},
    );
  }

  Future<void> receiveInward(String id) async {
    await _api.put(ApiConfig.inwardReceive(id), {});
  }

  // ---- Orders / Outward / Delivery ----
  Future<List<SalesOrder>> listOrders({String? status}) async {
    final json = await _api.get(
      ApiConfig.orders,
      query: status == null ? null : {'status': status},
    );
    final list = (json['data'] as Map<String, dynamic>?)?['orders'] as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(SalesOrder.fromJson).toList();
  }

  Future<SalesOrder> createOrder({
    required String customer,
    String customerPhone = '',
    String deliveryAddress = '',
    required String product,
    required double quantity,
    required String unit,
    double? unitPrice,
    String? godownId,
    String timeSlot = '',
  }) async {
    final body = <String, dynamic>{
      'customer': customer,
      'customerPhone': customerPhone,
      'deliveryAddress': deliveryAddress,
      'product': product,
      'quantity': quantity,
      'unit': unit,
      'timeSlot': timeSlot,
    };
    if (unitPrice != null) body['unitPrice'] = unitPrice;
    if (godownId != null && godownId.isNotEmpty) body['godown'] = godownId;
    final json = await _api.post(ApiConfig.orders, body);
    return SalesOrder.fromJson(
      ((json['data'] as Map<String, dynamic>?)?['order'] as Map<String, dynamic>?) ?? {},
    );
  }

  Future<void> updateOrderStatus(String id, String status, {String? timeSlot}) async {
    final body = <String, dynamic>{'status': status};
    if (timeSlot != null) body['timeSlot'] = timeSlot;
    await _api.put(ApiConfig.orderStatus(id), body);
  }

  // ---- Inter-Godown Transfers ----
  Future<List<StockTransfer>> listTransfers() async {
    final json = await _api.get(ApiConfig.transfers);
    final list = (json['data'] as Map<String, dynamic>?)?['transfers'] as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(StockTransfer.fromJson).toList();
  }

  Future<StockTransfer> createTransfer({
    required String fromGodownId,
    required String toGodownId,
    required String product,
    required double quantity,
    required String unit,
    String driver = '',
    String vehicle = '',
  }) async {
    final json = await _api.post(ApiConfig.transfers, {
      'fromGodown': fromGodownId,
      'toGodown': toGodownId,
      'product': product,
      'quantity': quantity,
      'unit': unit,
      'driver': driver,
      'vehicle': vehicle,
    });
    return StockTransfer.fromJson(
      ((json['data'] as Map<String, dynamic>?)?['transfer'] as Map<String, dynamic>?) ?? {},
    );
  }

  Future<void> receiveTransfer(String id) async {
    await _api.put(ApiConfig.transferReceive(id), {});
  }

  Future<void> cancelTransfer(String id) async {
    await _api.put(ApiConfig.transferCancel(id), {});
  }

  // ---- Purchase Orders ----
  Future<List<PurchaseOrder>> listPurchases() async {
    final json = await _api.get(ApiConfig.purchases);
    final list = (json['data'] as Map<String, dynamic>?)?['orders'] as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(PurchaseOrder.fromJson).toList();
  }

  Future<PurchaseOrder> createPurchase({
    required String supplier,
    required String product,
    required double quantity,
    required String unit,
    double estimatedValue = 0,
    String? godownId,
  }) async {
    final body = <String, dynamic>{
      'supplier': supplier,
      'product': product,
      'quantity': quantity,
      'unit': unit,
      'estimatedValue': estimatedValue,
    };
    if (godownId != null && godownId.isNotEmpty) body['godown'] = godownId;
    final json = await _api.post(ApiConfig.purchases, body);
    return PurchaseOrder.fromJson(
      ((json['data'] as Map<String, dynamic>?)?['order'] as Map<String, dynamic>?) ?? {},
    );
  }

  Future<void> approvePurchase(String id, {bool receiveNow = true}) async {
    await _api.put(ApiConfig.purchaseApprove(id), {'receiveNow': receiveNow});
  }

  Future<void> rejectPurchase(String id) async {
    await _api.put(ApiConfig.purchaseReject(id), {});
  }

  // ---- Accounts / Ledgers ----
  Future<({Map<String, double> summary, List<LedgerEntry> entries})> listAccounts() async {
    final json = await _api.get(ApiConfig.accounts);
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final rawSummary = data['summary'] as Map<String, dynamic>? ?? {};
    final summary = <String, double>{
      for (final e in rawSummary.entries) e.key: (e.value is num) ? (e.value as num).toDouble() : 0,
    };
    final list = data['entries'] as List? ?? [];
    final entries = list.whereType<Map<String, dynamic>>().map(LedgerEntry.fromJson).toList();
    return (summary: summary, entries: entries);
  }

  Future<LedgerEntry> createAccountEntry({
    required String type,
    required String partyName,
    required double amount,
    String notes = '',
    String status = 'pending',
  }) async {
    final json = await _api.post(ApiConfig.accounts, {
      'type': type,
      'partyName': partyName,
      'amount': amount,
      'notes': notes,
      'status': status,
    });
    return LedgerEntry.fromJson(
      ((json['data'] as Map<String, dynamic>?)?['entry'] as Map<String, dynamic>?) ?? {},
    );
  }

  Future<void> markAccountStatus(String id, String status) async {
    await _api.put(ApiConfig.accountById(id), {'status': status});
  }

  Future<void> deleteAccountEntry(String id) async {
    await _api.delete(ApiConfig.accountById(id));
  }
}
