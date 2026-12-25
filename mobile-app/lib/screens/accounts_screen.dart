import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/erp_provider.dart';
import '../widgets/erp_widgets.dart';
import '../widgets/state_views.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErpProvider>().loadAccounts();
    });
  }

  Future<void> _openCreateEntry() async {
    String type = 'receivable';
    final party = TextEditingController();
    final amount = TextEditingController();
    final notes = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Account Entry'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Entry Type'),
                  items: const [
                    DropdownMenuItem(value: 'receivable', child: Text('Customer Receivable')),
                    DropdownMenuItem(value: 'payable', child: Text('Supplier Payable')),
                    DropdownMenuItem(value: 'expense', child: Text('Operating Expense')),
                    DropdownMenuItem(value: 'cash', child: Text('Cash in Hand')),
                    DropdownMenuItem(value: 'bank', child: Text('Bank Balance')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => type = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: party, decoration: const InputDecoration(labelText: 'Party / Account Name')),
                const SizedBox(height: 10),
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                ),
                const SizedBox(height: 10),
                TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes (optional)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved != true || !mounted) return;
    final val = double.tryParse(amount.text.trim()) ?? -1;
    if (party.text.trim().isEmpty || val < 0) {
      showAppMessage(context, 'Enter party name and valid amount.');
      return;
    }

    final erp = context.read<ErpProvider>();
    final ok = await erp.createAccountEntry(
      type: type,
      partyName: party.text.trim(),
      amount: val,
      notes: notes.text.trim(),
    );
    if (!mounted) return;
    showAppMessage(context, ok ? 'Entry saved.' : (erp.errorMessage ?? 'Failed.'));
  }

  @override
  Widget build(BuildContext context) {
    final erp = context.watch<ErpProvider>();
    final s = erp.accountSummary;

    return Scaffold(
      drawer: const ErpDrawer(currentRoute: '/accounts'),
      appBar: AppBar(title: const Text('Accounts & Ledgers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateEntry,
        icon: const Icon(Icons.add),
        label: const Text('Add Entry'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<ErpProvider>().loadAccounts(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.5,
              children: [
                KpiCard(
                  icon: Icons.call_received,
                  label: 'Total Receivable',
                  value: formatInr(s['totalReceivable'] ?? 0),
                  valueColor: ErpColors.amber,
                ),
                KpiCard(
                  icon: Icons.call_made,
                  label: 'Total Payable',
                  value: formatInr(s['totalPayable'] ?? 0),
                  valueColor: ErpColors.red,
                ),
                KpiCard(
                  icon: Icons.payments_outlined,
                  label: 'Cash in Hand',
                  value: formatInr(s['cashBalance'] ?? 0),
                  valueColor: ErpColors.green,
                ),
                KpiCard(
                  icon: Icons.account_balance_outlined,
                  label: 'Bank Balance',
                  value: formatInr(s['bankBalance'] ?? 0),
                  valueColor: ErpColors.green,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Ledger Entries', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (erp.isLoading && erp.accountEntries.isEmpty)
              const LoadingView(message: 'Loading accounts…')
            else if (erp.accountEntries.isEmpty)
              EmptyView(
                message: 'No ledger entries yet. Track customer receivables, supplier payables, cash, bank or expenses.',
                actionLabel: 'Add Entry',
                onAction: _openCreateEntry,
              )
            else
              for (final e in erp.accountEntries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(e.partyName, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Text(formatInr(e.amount),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            StatusTag(e.type.toUpperCase(), color: ErpColors.accent),
                            const SizedBox(width: 6),
                            StatusTag(e.status),
                            if (e.notes.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(e.notes,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: ErpColors.text3, fontSize: 11.5)),
                              ),
                            ],
                          ],
                        ),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'paid') erp.markAccountStatus(e.id, 'paid');
                          if (v == 'overdue') erp.markAccountStatus(e.id, 'overdue');
                          if (v == 'delete') erp.deleteAccountEntry(e.id);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'paid', child: Text('Mark Paid')),
                          PopupMenuItem(value: 'overdue', child: Text('Mark Overdue')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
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
