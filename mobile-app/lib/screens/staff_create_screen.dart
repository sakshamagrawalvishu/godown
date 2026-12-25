import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/godown_provider.dart';
import '../providers/staff_provider.dart';
import '../widgets/state_views.dart';

class StaffCreateScreen extends StatefulWidget {
  const StaffCreateScreen({super.key});

  @override
  State<StaffCreateScreen> createState() => _StaffCreateScreenState();
}

class _StaffCreateScreenState extends State<StaffCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _role = 'GODOWN_INCHARGE';
  String? _godownId;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final g = context.read<GodownProvider>();
      if (g.godowns.isEmpty) g.loadGodowns();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<StaffProvider>();
    final ok = await provider.createStaff(
      name: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
      role: _role,
      mobile: _mobile.text.trim(),
      assignedGodownId: _godownId,
    );
    if (!mounted) return;
    if (ok) {
      showAppMessage(context, 'Staff account created.');
      context.pop();
    } else {
      showAppMessage(context, provider.errorMessage ?? 'Could not create account.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StaffProvider>();
    final isOwner = context.watch<AuthProvider>().isOwner;
    final godowns = context.watch<GodownProvider>().godowns;

    final roleOptions = <({String value, String label})>[
      if (isOwner) (value: 'MANAGER', label: 'Manager'),
      (value: 'GODOWN_INCHARGE', label: 'Godown Incharge'),
      (value: 'SALES', label: 'Sales Staff'),
      (value: 'DELIVERY', label: 'Delivery Staff'),
      (value: 'STAFF', label: 'General Staff'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Add Staff Account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a name.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _mobile,
                decoration: const InputDecoration(labelText: 'Mobile (optional)'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: roleOptions
                    .map((r) => DropdownMenuItem(value: r.value, child: Text(r.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _role = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _godownId ?? '',
                decoration: const InputDecoration(labelText: 'Assigned Godown'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('All Godowns')),
                  ...godowns.map((g) => DropdownMenuItem(value: g.id, child: Text(g.name))),
                ],
                onChanged: (v) => setState(() => _godownId = (v == null || v.isEmpty) ? null : v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                decoration: InputDecoration(
                  labelText: 'Login Password',
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                obscureText: _obscure,
                validator: (v) => (v == null || v.length < 6) ? 'Minimum 6 characters.' : null,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: provider.isSaving ? null : _submit,
                icon: const Icon(Icons.person_add, size: 18),
                label: const Text('Create Account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
