import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../models/app_user.dart';
import '../providers/staff_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StaffProvider>().loadStaff();
    });
  }

  Future<void> _toggleActive(AppUser user) async {
    final p = context.read<StaffProvider>();
    final ok = await p.updateStaff(user.id, isActive: !user.isActive);
    if (!mounted) return;
    showAppMessage(
      context,
      ok ? (user.isActive ? '${user.name} deactivated.' : '${user.name} activated.') : (p.errorMessage ?? 'Update failed.'),
    );
  }

  Future<void> _deleteStaff(AppUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove staff member?'),
        content: Text('Delete "${user.name}" (${ErpColors.roleLabel(user.role)}) from your workspace?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ErpColors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final p = context.read<StaffProvider>();
    final ok = await p.removeStaff(user.id);
    if (!mounted) return;
    showAppMessage(context, ok ? 'Staff removed.' : (p.errorMessage ?? 'Delete failed.'));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StaffProvider>();

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/staff'),
      appBar: AppBar(title: const Text('User Management')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/staff/new'),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add Account'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<StaffProvider>().loadStaff(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (provider.isLoading && provider.staff.isEmpty)
              const LoadingView(message: 'Loading staff…')
            else if (provider.staff.isEmpty)
              EmptyView(
                message: 'No staff accounts yet. Add Managers, Godown Incharges, Sales or Delivery staff.',
                actionLabel: 'Add Account',
                onAction: () => context.push('/staff/new'),
              )
            else
              for (final u in provider.staff)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: ErpColors.tint(ErpColors.roleColor(u.role), 0.2),
                            child: Text(u.initials,
                                style: TextStyle(
                                    color: ErpColors.roleColor(u.role),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(u.name,
                                          style: const TextStyle(
                                              fontSize: 15, fontWeight: FontWeight.w700)),
                                    ),
                                    const SizedBox(width: 6),
                                    StatusTag(
                                      ErpColors.roleLabel(u.role),
                                      color: ErpColors.roleColor(u.role),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(u.email,
                                    style: const TextStyle(fontSize: 12, color: ErpColors.text2)),
                                Text(
                                  '${u.assignedGodownName ?? 'All Godowns'}'
                                  '${u.mobile.isNotEmpty ? '  ·  ${u.mobile}' : ''}',
                                  style: const TextStyle(fontSize: 11.5, color: ErpColors.text3),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: u.isActive,
                                activeThumbColor: ErpColors.green,
                                onChanged: (_) => _toggleActive(u),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline,
                                    size: 19, color: ErpColors.red),
                                onPressed: () => _deleteStaff(u),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
