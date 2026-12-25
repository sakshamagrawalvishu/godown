import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/auth_provider.dart';

class StatusTag extends StatelessWidget {
  final String label;
  final Color? color;
  const StatusTag(this.label, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? ErpColors.statusColor(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ErpColors.tint(c),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: c.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? sub;
  final Color? valueColor;
  final VoidCallback? onTap;

  const KpiCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.sub,
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ErpColors.bg2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ErpColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: ErpColors.text2),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: ErpColors.text2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: valueColor ?? ErpColors.text,
            ),
          ),
          if (sub != null) ...[
            const SizedBox(height: 3),
            Text(sub!, style: const TextStyle(fontSize: 11, color: ErpColors.text2)),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12), child: content);
  }
}

class CapacityBar extends StatelessWidget {
  final String name;
  final int percent;
  final String? rightLabel;
  const CapacityBar({super.key, required this.name, required this.percent, this.rightLabel});

  @override
  Widget build(BuildContext context) {
    final p = percent.clamp(0, 100);
    final c = p >= 80
        ? ErpColors.green
        : p >= 45
            ? ErpColors.amber
            : ErpColors.red;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ),
              Text(
                rightLabel ?? '$p% capacity',
                style: TextStyle(fontSize: 12, color: c, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: p / 100,
              minHeight: 6,
              backgroundColor: ErpColors.bg4,
              valueColor: AlwaysStoppedAnimation<Color>(c),
            ),
          ),
        ],
      ),
    );
  }
}

class ErpDrawer extends StatelessWidget {
  final String currentRoute;
  const ErpDrawer({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final role = user?.normalizedRole ?? 'STAFF';

    final nav = <({String route, IconData icon, String label, bool show})>[
      (route: '/dashboard', icon: Icons.dashboard_outlined, label: 'Dashboard', show: true),
      (route: '/godowns', icon: Icons.warehouse_outlined, label: 'Godowns & Stock', show: true),
      (route: '/stock', icon: Icons.layers_outlined, label: 'Stock Overview', show: true),
      (route: '/inward', icon: Icons.move_to_inbox_outlined, label: 'Stock Inward', show: role != 'DELIVERY'),
      (route: '/orders', icon: Icons.outbox_outlined, label: 'Outward & Sales', show: role != 'GODOWN_INCHARGE'),
      (route: '/transfers', icon: Icons.swap_horiz, label: 'Inter-Godown Transfer', show: role != 'DELIVERY' && role != 'SALES'),
      (route: '/delivery', icon: Icons.local_shipping_outlined, label: 'Delivery Schedule', show: true),
      (route: '/purchases', icon: Icons.shopping_cart_outlined, label: 'Purchase Approval', show: role != 'DELIVERY' && role != 'SALES'),
      (route: '/profits', icon: Icons.trending_up, label: 'Profit Tracking', show: auth.isOwner),
      (route: '/accounts', icon: Icons.account_balance_wallet_outlined, label: 'Accounts', show: auth.canManage),
      (route: '/staff', icon: Icons.people_outline, label: 'User Management', show: auth.canManage),
    ];

    final roleColor = ErpColors.roleColor(role);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: ErpColors.border)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: ErpColors.accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.warehouse, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayBusiness ?? 'Godown ERP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const Text(
                          'MULTI-GODOWN ERP',
                          style: TextStyle(fontSize: 10, color: ErpColors.text2, letterSpacing: 0.6),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: ErpColors.border)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: ErpColors.tint(roleColor, 0.2),
                    child: Text(
                      user?.initials ?? 'U',
                      style: TextStyle(color: roleColor, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        Text(ErpColors.roleLabel(role),
                            style: TextStyle(fontSize: 11, color: roleColor)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 6, 16, 6),
                    child: Text('NAVIGATION',
                        style: TextStyle(fontSize: 10, color: ErpColors.text3, letterSpacing: 0.8)),
                  ),
                  for (final item in nav.where((e) => e.show))
                    Container(
                      decoration: BoxDecoration(
                        color: currentRoute == item.route
                            ? ErpColors.tint(ErpColors.accent, 0.14)
                            : Colors.transparent,
                        border: Border(
                          left: BorderSide(
                            color: currentRoute == item.route
                                ? ErpColors.accent
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          item.icon,
                          size: 20,
                          color: currentRoute == item.route ? ErpColors.accent : ErpColors.text2,
                        ),
                        title: Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: currentRoute == item.route
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: currentRoute == item.route ? ErpColors.accent : ErpColors.text2,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          if (currentRoute != item.route) context.go(item.route);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: ErpColors.red, size: 20),
              title: const Text('Logout', style: TextStyle(color: ErpColors.red, fontSize: 13.5)),
              onTap: () async {
                Navigator.pop(context);
                await context.read<AuthProvider>().logout();
                if (context.mounted) context.go('/login');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ErpQrDialog extends StatelessWidget {
  final String title;
  final String description;
  final String? code;
  const ErpQrDialog({super.key, required this.title, required this.description, this.code});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: ErpColors.green, size: 48),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ErpColors.text2, fontSize: 13)),
          if (code != null && code!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ErpColors.bg3,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ErpColors.border2),
              ),
              child: Column(
                children: [
                  const Icon(Icons.qr_code_2, size: 64, color: ErpColors.text),
                  const SizedBox(height: 4),
                  Text(code!,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, letterSpacing: 1.2, fontSize: 13)),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ],
    );
  }
}
