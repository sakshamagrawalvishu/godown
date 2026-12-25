import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/state_views.dart';

/// Dark ERP Login + Open Multi-Tenant Business Signup.
/// Anyone can create their own business workspace (OWNER) or log in as Owner/Staff.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isRegister = false;
  bool _obscure = true;

  @override
  void dispose() {
    _business.dispose();
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = _isRegister
        ? await auth.register(
            businessName: _business.text,
            name: _name.text,
            email: _email.text,
            password: _password.text,
            mobile: _mobile.text,
          )
        : await auth.login(email: _email.text, password: _password.text);
    if (!mounted) return;
    if (ok) {
      context.go('/dashboard');
    } else {
      showAppMessage(context, auth.errorMessage ?? 'Authentication failed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: ErpColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: ErpColors.accent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.warehouse, color: Colors.white, size: 28),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Godown ERP',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isRegister
                              ? 'Create your own business workspace'
                              : 'Multi-Godown Inventory Management',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12.5, color: ErpColors.text2),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: ErpColors.bg3,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _ModeTab(
                                  label: 'Login',
                                  active: !_isRegister,
                                  onTap: () => setState(() => _isRegister = false),
                                ),
                              ),
                              Expanded(
                                child: _ModeTab(
                                  label: 'Create Business',
                                  active: _isRegister,
                                  onTap: () => setState(() => _isRegister = true),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_isRegister) ...[
                          TextFormField(
                            controller: _business,
                            decoration: const InputDecoration(
                              labelText: 'Business / Shop Name',
                              hintText: 'e.g. Maruti Sales',
                              prefixIcon: Icon(Icons.storefront_outlined, size: 19),
                            ),
                            validator: (v) =>
                                _isRegister && (v == null || v.trim().isEmpty)
                                    ? 'Enter your business name.'
                                    : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _name,
                            decoration: const InputDecoration(
                              labelText: 'Your Full Name',
                              prefixIcon: Icon(Icons.person_outline, size: 19),
                            ),
                            validator: (v) =>
                                _isRegister && (v == null || v.trim().isEmpty)
                                    ? 'Enter your name.'
                                    : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _mobile,
                            decoration: const InputDecoration(
                              labelText: 'Mobile (optional)',
                              prefixIcon: Icon(Icons.phone_outlined, size: 19),
                            ),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _email,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined, size: 19),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) =>
                              (v == null || !v.contains('@')) ? 'Enter a valid email.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline, size: 19),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, size: 19),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          obscureText: _obscure,
                          validator: (v) =>
                              (v == null || v.length < 6) ? 'Minimum 6 characters.' : null,
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: auth.busy ? null : _submit,
                          icon: auth.busy
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Icon(_isRegister ? Icons.rocket_launch : Icons.login, size: 18),
                          label: Text(_isRegister ? 'Create My Inventory' : 'Login'),
                        ),
                        if (!_isRegister)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: auth.busy ? null : () => context.push('/forgot-password'),
                              child: const Text('Forgot Password?'),
                            ),
                          ),
                        const SizedBox(height: 14),
                        const Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _RoleBadge('Owner', ErpColors.amber),
                            _RoleBadge('Manager', ErpColors.accent),
                            _RoleBadge('Incharge', ErpColors.green),
                            _RoleBadge('Sales', ErpColors.purple),
                            _RoleBadge('Delivery', ErpColors.cyan),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ModeTab({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? ErpColors.bg2 : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? ErpColors.text : ErpColors.text2,
          ),
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _RoleBadge(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ErpColors.tint(color),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(label, style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
