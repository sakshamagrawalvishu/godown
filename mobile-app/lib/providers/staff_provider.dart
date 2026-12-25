import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/app_user.dart';
import '../services/staff_service.dart';
import 'auth_provider.dart';

class StaffProvider extends ChangeNotifier {
  final StaffService _service;
  final AuthProvider _auth;

  StaffProvider(this._service, this._auth);

  List<AppUser> staff = [];
  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;

  Future<void> loadStaff() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      staff = await _service.getStaff();
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _auth.handleUnauthorized();
      errorMessage = e.displayMessage;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createStaff({
    required String name,
    required String email,
    required String password,
    required String role,
    String mobile = '',
    String? assignedGodownId,
  }) async {
    isSaving = true;
    errorMessage = null;
    notifyListeners();
    try {
      final created = await _service.createStaff(
        name: name,
        email: email,
        password: password,
        role: role,
        mobile: mobile,
        assignedGodownId: assignedGodownId,
      );
      staff = [created, ...staff];
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _auth.handleUnauthorized();
      errorMessage = e.displayMessage;
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateStaff(
    String id, {
    String? name,
    String? mobile,
    String? role,
    String? assignedGodownId,
    bool? isActive,
  }) async {
    isSaving = true;
    errorMessage = null;
    notifyListeners();
    try {
      final updated = await _service.updateStaff(
        id,
        name: name,
        mobile: mobile,
        role: role,
        assignedGodownId: assignedGodownId,
        isActive: isActive,
      );
      staff = staff.map((u) => u.id == id ? updated : u).toList();
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _auth.handleUnauthorized();
      errorMessage = e.displayMessage;
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> removeStaff(String id) async {
    isSaving = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _service.deleteStaff(id);
      staff = staff.where((u) => u.id != id).toList();
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _auth.handleUnauthorized();
      errorMessage = e.displayMessage;
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }
}
