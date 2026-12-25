import 'package:flutter/material.dart';

/// Dark ERP visual system inspired by the Maruti Sales ERP v2.0 prototype.
class ErpColors {
  static const Color bg = Color(0xFF0F1117);
  static const Color bg2 = Color(0xFF161B27);
  static const Color bg3 = Color(0xFF1E2535);
  static const Color bg4 = Color(0xFF252D3D);
  static const Color border = Color(0xFF2A3348);
  static const Color border2 = Color(0xFF3A4460);
  static const Color text = Color(0xFFE8EAF0);
  static const Color text2 = Color(0xFF8B93A8);
  static const Color text3 = Color(0xFF5A6278);

  static const Color accent = Color(0xFF4F7DF9);
  static const Color accentDark = Color(0xFF3560D0);
  static const Color green = Color(0xFF22C55E);
  static const Color red = Color(0xFFEF4444);
  static const Color amber = Color(0xFFF59E0B);
  static const Color purple = Color(0xFFA855F7);
  static const Color cyan = Color(0xFF06B6D4);

  static Color tint(Color c, [double alpha = 0.14]) => c.withValues(alpha: alpha);

  static Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'received':
      case 'delivered':
      case 'approved':
      case 'paid':
      case 'active':
      case 'ok':
        return green;
      case 'dispatched':
        return accent;
      case 'in-transit':
        return cyan;
      case 'pending':
        return amber;
      case 'rejected':
      case 'cancelled':
      case 'overdue':
      case 'inactive':
      case 'low':
        return red;
      default:
        return amber;
    }
  }

  static String roleLabel(String role) {
    switch (role.toUpperCase()) {
      case 'OWNER':
        return 'Owner';
      case 'MANAGER':
        return 'Manager';
      case 'GODOWN_INCHARGE':
        return 'Godown Incharge';
      case 'SALES':
        return 'Sales Staff';
      case 'DELIVERY':
        return 'Delivery Staff';
      case 'STAFF':
        return 'Staff';
      default:
        return role;
    }
  }

  static Color roleColor(String role) {
    switch (role.toUpperCase()) {
      case 'OWNER':
        return amber;
      case 'MANAGER':
        return accent;
      case 'GODOWN_INCHARGE':
        return green;
      case 'SALES':
        return purple;
      case 'DELIVERY':
        return cyan;
      default:
        return text2;
    }
  }
}

ThemeData buildErpTheme() {
  const base = ColorScheme.dark(
    primary: ErpColors.accent,
    onPrimary: Colors.white,
    secondary: ErpColors.cyan,
    surface: ErpColors.bg2,
    onSurface: ErpColors.text,
    error: ErpColors.red,
    outline: ErpColors.border2,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: base,
    scaffoldBackgroundColor: ErpColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: ErpColors.bg2,
      foregroundColor: ErpColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: ErpColors.text,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      shape: Border(bottom: BorderSide(color: ErpColors.border)),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: ErpColors.bg2,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: ErpColors.bg2,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: ErpColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ErpColors.bg3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      labelStyle: const TextStyle(color: ErpColors.text2, fontSize: 13),
      hintStyle: const TextStyle(color: ErpColors.text3, fontSize: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ErpColors.border2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ErpColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ErpColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ErpColors.red, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ErpColors.accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ErpColors.text,
        side: const BorderSide(color: ErpColors.border2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: ErpColors.accent,
      foregroundColor: Colors.white,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ErpColors.bg2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: ErpColors.border2),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: ErpColors.bg2,
      selectedItemColor: ErpColors.accent,
      unselectedItemColor: ErpColors.text2,
      type: BottomNavigationBarType.fixed,
    ),
    dividerTheme: const DividerThemeData(color: ErpColors.border, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ErpColors.bg3,
      contentTextStyle: const TextStyle(color: ErpColors.text),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: ErpColors.border2),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

String formatInr(double value) {
  final abs = value.abs();
  final prefix = value < 0 ? '-₹' : '₹';
  if (abs >= 10000000) return '$prefix${(abs / 10000000).toStringAsFixed(2)}Cr';
  if (abs >= 100000) return '$prefix${(abs / 100000).toStringAsFixed(1)}L';
  if (abs >= 1000) return '$prefix${(abs / 1000).toStringAsFixed(1)}K';
  return '$prefix${abs.toStringAsFixed(abs == abs.roundToDouble() ? 0 : 1)}';
}

String formatQty(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(2);
