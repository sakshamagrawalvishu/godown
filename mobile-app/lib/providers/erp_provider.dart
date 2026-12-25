import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/erp_models.dart';
import '../services/erp_service.dart';
import 'auth_provider.dart';

class ErpProvider extends ChangeNotifier {
  final ErpService _service;
  final AuthProvider _auth;

  ErpProvider(this._service, this._auth);

  DashboardData? dashboard;
  List<InwardEntry> inwardEntries = [];
  List<SalesOrder> orders = [];
  List<StockTransfer> transfers = [];
  List<PurchaseOrder> purchases = [];
  Map<String, double> accountSummary = {};
  List<LedgerEntry> accountEntries = [];

  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;

  Future<T?> _guard<T>(Future<T> Function() fn, {bool saving = false}) async {
    if (saving) {
      isSaving = true;
    } else {
      isLoading = true;
    }
    errorMessage = null;
    notifyListeners();
    try {
      return await fn();
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _auth.handleUnauthorized();
      errorMessage = e.displayMessage;
      return null;
    } catch (e) {
      errorMessage = e.toString();
      return null;
    } finally {
      if (saving) {
        isSaving = false;
      } else {
        isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> loadDashboard() => _guard(() async {
        dashboard = await _service.getDashboard();
      });

  Future<void> loadInward() => _guard(() async {
        inwardEntries = await _service.listInward();
      });

  Future<InwardEntry?> createInward({
    required String supplier,
    required String product,
    required double quantity,
    required String unit,
    required String godownId,
    String vehicle = '',
    double unitCost = 0,
    String status = 'received',
  }) =>
      _guard(() async {
        final created = await _service.createInward(
          supplier: supplier,
          product: product,
          quantity: quantity,
          unit: unit,
          godownId: godownId,
          vehicle: vehicle,
          unitCost: unitCost,
          status: status,
        );
        inwardEntries = [created, ...inwardEntries];
        return created;
      }, saving: true);

  Future<bool> receiveInward(String id) async {
    final ok = await _guard(() async {
      await _service.receiveInward(id);
      inwardEntries = await _service.listInward();
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<void> loadOrders() => _guard(() async {
        orders = await _service.listOrders();
      });

  Future<SalesOrder?> createOrder({
    required String customer,
    String customerPhone = '',
    String deliveryAddress = '',
    required String product,
    required double quantity,
    required String unit,
    double? unitPrice,
    String? godownId,
    String timeSlot = '',
  }) =>
      _guard(() async {
        final created = await _service.createOrder(
          customer: customer,
          customerPhone: customerPhone,
          deliveryAddress: deliveryAddress,
          product: product,
          quantity: quantity,
          unit: unit,
          unitPrice: unitPrice,
          godownId: godownId,
          timeSlot: timeSlot,
        );
        orders = [created, ...orders];
        return created;
      }, saving: true);

  Future<bool> updateOrderStatus(String id, String status, {String? timeSlot}) async {
    final ok = await _guard(() async {
      await _service.updateOrderStatus(id, status, timeSlot: timeSlot);
      orders = await _service.listOrders();
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<void> loadTransfers() => _guard(() async {
        transfers = await _service.listTransfers();
      });

  Future<StockTransfer?> createTransfer({
    required String fromGodownId,
    required String toGodownId,
    required String product,
    required double quantity,
    required String unit,
    String driver = '',
    String vehicle = '',
  }) =>
      _guard(() async {
        final created = await _service.createTransfer(
          fromGodownId: fromGodownId,
          toGodownId: toGodownId,
          product: product,
          quantity: quantity,
          unit: unit,
          driver: driver,
          vehicle: vehicle,
        );
        transfers = [created, ...transfers];
        return created;
      }, saving: true);

  Future<bool> receiveTransfer(String id) async {
    final ok = await _guard(() async {
      await _service.receiveTransfer(id);
      transfers = await _service.listTransfers();
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<bool> cancelTransfer(String id) async {
    final ok = await _guard(() async {
      await _service.cancelTransfer(id);
      transfers = await _service.listTransfers();
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<void> loadPurchases() => _guard(() async {
        purchases = await _service.listPurchases();
      });

  Future<bool> createPurchase({
    required String supplier,
    required String product,
    required double quantity,
    required String unit,
    double estimatedValue = 0,
    String? godownId,
  }) async {
    final ok = await _guard(() async {
      final created = await _service.createPurchase(
        supplier: supplier,
        product: product,
        quantity: quantity,
        unit: unit,
        estimatedValue: estimatedValue,
        godownId: godownId,
      );
      purchases = [created, ...purchases];
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<bool> approvePurchase(String id, {bool receiveNow = true}) async {
    final ok = await _guard(() async {
      await _service.approvePurchase(id, receiveNow: receiveNow);
      purchases = await _service.listPurchases();
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<bool> rejectPurchase(String id) async {
    final ok = await _guard(() async {
      await _service.rejectPurchase(id);
      purchases = await _service.listPurchases();
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<void> loadAccounts() => _guard(() async {
        final res = await _service.listAccounts();
        accountSummary = res.summary;
        accountEntries = res.entries;
      });

  Future<bool> createAccountEntry({
    required String type,
    required String partyName,
    required double amount,
    String notes = '',
    String status = 'pending',
  }) async {
    final ok = await _guard(() async {
      await _service.createAccountEntry(
        type: type,
        partyName: partyName,
        amount: amount,
        notes: notes,
        status: status,
      );
      final res = await _service.listAccounts();
      accountSummary = res.summary;
      accountEntries = res.entries;
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<bool> markAccountStatus(String id, String status) async {
    final ok = await _guard(() async {
      await _service.markAccountStatus(id, status);
      final res = await _service.listAccounts();
      accountSummary = res.summary;
      accountEntries = res.entries;
      return true;
    }, saving: true);
    return ok == true;
  }

  Future<bool> deleteAccountEntry(String id) async {
    final ok = await _guard(() async {
      await _service.deleteAccountEntry(id);
      final res = await _service.listAccounts();
      accountSummary = res.summary;
      accountEntries = res.entries;
      return true;
    }, saving: true);
    return ok == true;
  }
}
