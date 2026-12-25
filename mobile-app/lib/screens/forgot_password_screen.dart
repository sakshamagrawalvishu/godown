import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/erp_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/state_views.dart';

/// 2-step Forgot Password flow:
/// 1) Request 6-digit OTP via email (POST /api/auth/forgot-password)
/// 2) Enter OTP + new password (POST /api/auth/reset-password)
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailForm = GlobalKey<FormState>();
  final _resetForm = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _newPass = TextEditingController();
  final _confirmPass = TextEditingController();

  bool _otpSent = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _newPass.dispose();
    _confirmPass.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_emailForm.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final msg = await auth.requestPasswordReset(email: _email.text);
    if (!mounted) return;
    if (msg != null) {
      setState(() => _otpSent = true);
      showAppMessage(context, msg);
    } else {
      showAppMessage(context, auth.errorMessage ?? 'Could not send reset code.');
    }
  }

  Future<void> _submitReset() async {
    if (!_resetForm.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final msg = await auth.resetPassword(
      email: _email.text,
      otp: _otp.text,
      newPassword: _newPass.text,
    );
    if (!mounted) return;
    if (msg != null) {
      showAppMessage(context, msg);
      context.go('/login');
    } else {
      showAppMessage(context, auth.errorMessage ?? 'Password reset failed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: ErpColors.bg,
      appBar: AppBar(title: const Text('Reset Password')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: ErpColors.tint(ErpColors.accent, 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _otpSent ? Icons.mark_email_read_outlined : Icons.lock_reset,
                          color: ErpColors.accent,
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _otpSent ? 'Enter Reset Code' : 'Forgot Password?',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _otpSent
                          ? 'We sent a 6-digit code to ${_email.text.trim()}. Enter it below with your new password.'
                          : 'Enter your registered email and we will send you a 6-digit verification code.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: ErpColors.text2, fontSize: 12.5),
                    ),
                    const SizedBox(height: 20),
                    if (!_otpSent)
                      Form(
                        key: _emailForm,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _email,
                              decoration: const InputDecoration(
                                labelText: 'Registered Email',
                                prefixIcon: Icon(Icons.email_outlined, size: 19),
                              ),
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) =>
                                  (v == null || !v.contains('@')) ? 'Enter a valid email.' : null,
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              onPressed: auth.busy ? null : _sendOtp,
                              icon: auth.busy
                                  ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.send, size: 18),
                              label: const Text('Send 6-Digit Code'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: auth.busy
                                  ? null
                                  : () {
                                      if (!_emailForm.currentState!.validate()) return;
                                      setState(() => _otpSent = true);
                                    },
                              child: const Text('Already have a code? Enter OTP'),
                            ),
                          ],
                        ),
                      )
                    else
                      Form(
                        key: _resetForm,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _otp,
                              decoration: const InputDecoration(
                                labelText: '6-Digit Code',
                                prefixIcon: Icon(Icons.pin_outlined, size: 19),
                              ),
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              validator: (v) => (v == null || !RegExp(r'^\d{6}$').hasMatch(v.trim()))
                                  ? 'Enter the 6-digit code.'
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _newPass,
                              decoration: InputDecoration(
                                labelText: 'New Password',
                                prefixIcon: const Icon(Icons.lock_outline, size: 19),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscure ? Icons.visibility : Icons.visibility_off,
                                    size: 19,
                                  ),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              obscureText: _obscure,
                              validator: (v) => (v == null || v.length < 6)
                                  ? 'Minimum 6 characters.'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _confirmPass,
                              decoration: const InputDecoration(
                                labelText: 'Confirm Password',
                                prefixIcon: Icon(Icons.lock_outline, size: 19),
                              ),
                              obscureText: _obscure,
                              validator: (v) => v != _newPass.text ? 'Passwords do not match.' : null,
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              onPressed: auth.busy ? null : _submitReset,
                              icon: auth.busy
                                  ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.check, size: 18),
                              label: const Text('Reset Password'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: auth.busy ? null : () => setState(() => _otpSent = false),
                              child: const Text('Change email / resend code'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
