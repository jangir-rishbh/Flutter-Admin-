import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_service.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/brand_logo.dart';

enum _LoginUiStep { credentials, chooseMethod, verifyOtp }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  _LoginUiStep _step = _LoginUiStep.credentials;
  String _selectedMethod = 'email'; // 'email' | 'mobile'
  bool _isEmailVerifyFlow = false;

  bool _obscure = true;
  bool _loading = false;
  String? _error;

  Timer? _countdownTimer;
  int _otpSecondsLeft = 0;
  int _resendCooldown = 0;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startOtpTimers() {
    _countdownTimer?.cancel();
    setState(() {
      _otpSecondsLeft = 300;
      _resendCooldown = 30;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_otpSecondsLeft > 0) _otpSecondsLeft--;
        if (_resendCooldown > 0) _resendCooldown--;
        if (_otpSecondsLeft <= 0 && _resendCooldown <= 0) {
          _countdownTimer?.cancel();
        }
      });
    });
  }

  String _formatClock(int secs) {
    final m = secs ~/ 60;
    final s = secs % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _submitCredentials() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await AuthController.instance.login(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (!mounted) return;

      if (result.nextStep == LoginNextStep.authenticated) {
        showAppToast(context, 'Welcome back to Ma Baba Admin Console');
        context.go('/');
        return;
      }

      if (result.nextStep == LoginNextStep.emailNotVerified) {
        await AuthController.instance.sendLoginVerifyOtp(result.email);
        if (!mounted) return;
        _isEmailVerifyFlow = true;
        _selectedMethod = 'email';
        _otpCtrl.clear();
        setState(() => _step = _LoginUiStep.verifyOtp);
        _startOtpTimers();
        showAppToast(context, 'Verification OTP sent to ${result.email}');
        return;
      }

      // otpMethodRequired
      _isEmailVerifyFlow = false;
      setState(() => _step = _LoginUiStep.chooseMethod);
    } catch (e) {
      if (mounted) setState(() => _error = ApiClient.readableError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendOtpForSelectedMethod() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final email = _emailCtrl.text.trim().toLowerCase();
      if (_isEmailVerifyFlow) {
        await AuthController.instance.sendLoginVerifyOtp(email);
      } else if (_selectedMethod == 'mobile') {
        await AuthController.instance.sendLoginMobileOtp(email);
      } else {
        await AuthController.instance.sendLoginEmailOtp(email);
      }
      if (!mounted) return;
      _otpCtrl.clear();
      setState(() => _step = _LoginUiStep.verifyOtp);
      _startOtpTimers();
      showAppToast(
        context,
        _selectedMethod == 'mobile'
            ? 'Login OTP sent to your registered mobile number'
            : 'Login OTP sent to $email',
      );
    } catch (e) {
      if (mounted) setState(() => _error = ApiClient.readableError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtpSubmit() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 4) {
      setState(() => _error = 'Please enter the 6-digit OTP code.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthController.instance.verifyLoginOtp(
        email: _emailCtrl.text,
        otp: code,
        isEmailVerify: _isEmailVerifyFlow,
      );
      if (mounted) {
        _countdownTimer?.cancel();
        showAppToast(context, 'Welcome back to Ma Baba Admin Console');
        context.go('/');
      }
    } catch (e) {
      if (mounted) setState(() => _error = ApiClient.readableError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompact = MediaQuery.sizeOf(context).width < 520;
    final currentMode = ThemeController.instance.themeMode;

    final bgColor = isDark ? AppColors.darkBg : const Color(0xFFF3F5FA);
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final cardBorder = isDark ? AppColors.darkBorder : AppColors.border;
    final titleColor = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final mutedColor = isDark ? AppColors.darkTextMuted : AppColors.textMuted;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          Positioned(
            top: -140,
            right: -100,
            child: Container(
              height: 400,
              width: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -100,
            child: Container(
              height: 360,
              width: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF0EA5E9).withValues(alpha: isDark ? 0.10 : 0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top Bar with Mode Switcher ONLY on Login Page
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _ThemeModePill(
                        currentMode: currentMode,
                        isDark: isDark,
                        onChanged: (mode) => ThemeController.instance.setThemeMode(mode),
                      ),
                    ],
                  ),
                ),

                // Centered Login Card
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 24, vertical: 16),
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 440),
                        padding: EdgeInsets.all(isCompact ? 22 : 34),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: cardBorder),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.06),
                              blurRadius: 36,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Centered Circular Brand Header
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const MaBabaLogo(size: 78, isCircular: true),
                                const SizedBox(height: 14),
                                Text(
                                  'Ma Baba Cloth Store',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Super Admin Panel',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: mutedColor,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            if (_error != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.danger.withValues(alpha: 0.14)
                                      : AppColors.dangerSoft,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline, color: AppColors.danger, size: 18),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: TextStyle(
                                          color: isDark ? const Color(0xFFFDA4AF) : AppColors.danger,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            if (_step == _LoginUiStep.credentials)
                              _buildCredentialsStep(isDark, titleColor, mutedColor)
                            else if (_step == _LoginUiStep.chooseMethod)
                              _buildChooseMethodStep(isDark, titleColor, mutedColor, cardBorder)
                            else
                              _buildVerifyOtpStep(isDark, titleColor, mutedColor),

                            const SizedBox(height: 18),

                            // Environment Status Footer
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkSurfaceSubtle : AppColors.bg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: cardBorder),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    height: 7,
                                    width: 7,
                                    decoration: const BoxDecoration(
                                      color: AppColors.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      AppConfig.isLocalEnvironment
                                          ? 'Local Mode • SQLite Database'
                                          : 'Production Mode • Supabase Cloud',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: mutedColor),
                                    ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCredentialsStep(bool isDark, Color titleColor, Color mutedColor) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Sign in to continue',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: titleColor,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Authorized administrator accounts only.',
            style: TextStyle(fontSize: 12.5, color: mutedColor),
          ),
          const SizedBox(height: 22),

          Text(
            'Admin Email',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'admin@mababa.store',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!v.contains('@')) return 'Enter a valid email address';
              return null;
            },
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Password',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => context.go('/forgot-password'),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'Forgot password?',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFF818CF8) : AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscure,
            onFieldSubmitted: (_) => _submitCredentials(),
            decoration: InputDecoration(
              hintText: '••••••••',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 18,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) => (v == null || v.isEmpty) ? 'Password is required' : null,
          ),
          const SizedBox(height: 24),

          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: _loading ? null : _submitCredentials,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
              ),
              child: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(child: Text('Sign In to Admin', overflow: TextOverflow.ellipsis)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 17),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChooseMethodStep(bool isDark, Color titleColor, Color mutedColor, Color cardBorder) {
    final methods = [
      ('email', Icons.mail_outline_rounded, 'Email Passcode', 'Send 6-digit code to ${_emailCtrl.text.trim()}'),
      ('mobile', Icons.smartphone_rounded, 'Mobile SMS Passcode', 'Send 6-digit code to your registered mobile'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton.icon(
          onPressed: _loading ? null : () => setState(() {
            _step = _LoginUiStep.credentials;
            _error = null;
          }),
          icon: const Icon(Icons.arrow_back_rounded, size: 16),
          label: const Text('Back to credentials'),
          style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
        ),
        const SizedBox(height: 8),
        Text(
          '2-Step Security Verification',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: titleColor),
        ),
        const SizedBox(height: 4),
        Text(
          'Credentials verified! Choose where to receive your login OTP.',
          style: TextStyle(fontSize: 12.5, color: mutedColor),
        ),
        const SizedBox(height: 18),

        ...methods.map((m) {
          final selected = _selectedMethod == m.$1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => setState(() => _selectedMethod = m.$1),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.06)
                      : (isDark ? AppColors.darkSurfaceSubtle : AppColors.bg),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? AppColors.primary : cardBorder,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(m.$2, size: 20, color: selected ? AppColors.primary : mutedColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.$3, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: titleColor)),
                          Text(m.$4, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: mutedColor)),
                        ],
                      ),
                    ),
                    Icon(
                      selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      color: selected ? AppColors.primary : mutedColor,
                      size: 19,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 14),

        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: _loading ? null : _sendOtpForSelectedMethod,
            child: _loading
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Send Passcode'),
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyOtpStep(bool isDark, Color titleColor, Color mutedColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton.icon(
          onPressed: _loading
              ? null
              : () => setState(() {
                    _step = _isEmailVerifyFlow ? _LoginUiStep.credentials : _LoginUiStep.chooseMethod;
                    _error = null;
                  }),
          icon: const Icon(Icons.arrow_back_rounded, size: 16),
          label: const Text('Change method'),
          style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
        ),
        const SizedBox(height: 8),
        Text(
          'Enter 6-Digit Passcode',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: titleColor),
        ),
        const SizedBox(height: 4),
        Text(
          'Sent to ${_emailCtrl.text.trim().toLowerCase()}. Valid for ${_formatClock(_otpSecondsLeft)}.',
          style: TextStyle(fontSize: 12.5, color: mutedColor),
        ),
        const SizedBox(height: 18),

        TextField(
          controller: _otpCtrl,
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofocus: true,
          textAlign: TextAlign.center,
          onSubmitted: (_) => _verifyOtpSubmit(),
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 10, color: titleColor),
          decoration: const InputDecoration(
            counterText: '',
            hintText: '••••••',
          ),
        ),
        const SizedBox(height: 18),

        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: _loading ? null : _verifyOtpSubmit,
            child: _loading
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Verify & Enter Admin'),
          ),
        ),
        const SizedBox(height: 12),

        Center(
          child: TextButton(
            onPressed: (_loading || _resendCooldown > 0) ? null : _sendOtpForSelectedMethod,
            child: Text(
              _resendCooldown > 0 ? 'Resend OTP in ${_resendCooldown}s' : 'Resend OTP',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _ThemeModePill extends StatelessWidget {
  final ThemeMode currentMode;
  final bool isDark;
  final ValueChanged<ThemeMode> onChanged;

  const _ThemeModePill({
    required this.currentMode,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final containerBg = isDark ? AppColors.darkSurface : Colors.white;
    final containerBorder = isDark ? AppColors.darkBorder : AppColors.border;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: containerBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeChip(
            label: 'System',
            icon: Icons.brightness_auto_rounded,
            selected: currentMode == ThemeMode.system,
            isDark: isDark,
            onTap: () => onChanged(ThemeMode.system),
          ),
          _ModeChip(
            label: 'Light',
            icon: Icons.light_mode_rounded,
            selected: currentMode == ThemeMode.light,
            isDark: isDark,
            onTap: () => onChanged(ThemeMode.light),
          ),
          _ModeChip(
            label: 'Dark',
            icon: Icons.dark_mode_rounded,
            selected: currentMode == ThemeMode.dark,
            isDark: isDark,
            onTap: () => onChanged(ThemeMode.dark),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? AppColors.primary : const Color(0xFF0F172A);
    final inactiveText = isDark ? AppColors.darkTextMuted : AppColors.textMuted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : inactiveText,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : inactiveText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
