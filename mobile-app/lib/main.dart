import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/erp_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/erp_provider.dart';
import 'providers/godown_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/staff_provider.dart';
import 'routes/app_router.dart';
import 'services/erp_service.dart';
import 'services/godown_service.dart';
import 'services/inventory_service.dart';
import 'services/staff_service.dart';

void main() {
  runApp(const GodownApp());
}

class GodownApp extends StatefulWidget {
  const GodownApp({super.key});

  @override
  State<GodownApp> createState() => _GodownAppState();
}

class _GodownAppState extends State<GodownApp> {
  late final AuthProvider _auth;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider();
    // Create GoRouter ONCE so auth.notifyListeners() (e.g. busy=true during
    // login or OTP send) refreshes redirects without destroying screen state.
    _router = buildRouter(_auth);
    WidgetsBinding.instance.addPostFrameCallback((_) => _auth.bootstrap());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProxyProvider<AuthProvider, GodownProvider>(
          create: (ctx) => GodownProvider(
            GodownService(ctx.read<AuthProvider>().apiClient),
            ctx.read<AuthProvider>(),
          ),
          update: (_, auth, prev) => prev ?? GodownProvider(GodownService(auth.apiClient), auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, InventoryProvider>(
          create: (ctx) => InventoryProvider(
            InventoryService(ctx.read<AuthProvider>().apiClient),
            ctx.read<AuthProvider>(),
          ),
          update: (_, auth, prev) =>
              prev ?? InventoryProvider(InventoryService(auth.apiClient), auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, StaffProvider>(
          create: (ctx) => StaffProvider(
            StaffService(ctx.read<AuthProvider>().apiClient),
            ctx.read<AuthProvider>(),
          ),
          update: (_, auth, prev) => prev ?? StaffProvider(StaffService(auth.apiClient), auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ErpProvider>(
          create: (ctx) => ErpProvider(
            ErpService(ctx.read<AuthProvider>().apiClient),
            ctx.read<AuthProvider>(),
          ),
          update: (_, auth, prev) => prev ?? ErpProvider(ErpService(auth.apiClient), auth),
        ),
      ],
      child: MaterialApp.router(
        title: 'Godown ERP',
        debugShowCheckedModeBanner: false,
        theme: buildErpTheme(),
        routerConfig: _router,
      ),
    );
  }
}
