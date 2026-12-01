import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_service.dart';
import '../../core/theme/app_theme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  int _step = 1; // 1 = Email, 2 = OTP, 3 = New Password
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String _resetToken = '';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_emailCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your email address');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthController.instance.sendResetOtp(_emailCtrl.text);
      if (mounted) {
        setState(() => _step = 2);
        showAppToast(context, 'OTP sent to your registered email');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpCtrl.text.trim().length < 4) {
      setState(() => _error = 'Enter the valid OTP code');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await AuthController.instance.verifyResetOtp(
        email: _emailCtrl.text,
        otp: _otpCtrl.text,
      );
      if (mounted) {
        setState(() {
          _resetToken = token;
          _step = 3;
        });
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPass() async {
    if (_passCtrl.text.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters');
      return;
    }
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthController.instance.resetPassword(
        email: _emailCtrl.text,
        resetToken: _resetToken,
        newPassword: _passCtrl.text,
      );
      if (mounted) {
        showAppToast(context, 'Password updated! Please sign in.');
        context.go('/login');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextButton.icon(
                  onPressed: () => context.go('/login'),
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Back to Login'),
                  style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
                ),
                const SizedBox(height: 12),
                Text(
                  'Reset Admin Password',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  _step == 1
                      ? 'Enter your admin email to receive a verification OTP.'
                      : _step == 2
                          ? 'Enter the OTP sent to ${_emailCtrl.text}.'
                          : 'Set a strong new password for your account.',
                  style: TextStyle(fontSize: 12.5, color: c.textMuted),
                ),
                const SizedBox(height: 20),

                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.dangerSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: c.danger.withValues(alpha: 0.35)),
                    ),
                    child: Text(_error!, style: TextStyle(color: c.danger, fontSize: 12)),
                  ),
                  const SizedBox(height: 14),
                ],

                if (_step == 1) ...[
                  TextField(
                    controller: _emailCtrl,
                    decoration: const InputDecoration(labelText: 'Admin Email', hintText: 'admin@mababa.store'),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _loading ? null : _sendOtp,
                    child: Text(_loading ? 'Sending...' : 'Send Reset OTP'),
                  ),
                ] else if (_step == 2) ...[
                  TextField(
                    controller: _otpCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'OTP Code', hintText: '6-digit code'),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _loading ? null : _verifyOtp,
                    child: Text(_loading ? 'Verifying...' : 'Verify OTP'),
                  ),
                ] else ...[
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'New Password'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Confirm New Password'),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _loading ? null : _resetPass,
                    child: Text(_loading ? 'Updating...' : 'Reset Password'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
