import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/network/result.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/raqmify_action.dart';
import '../../providers/auth_provider.dart';
import 'widgets/emerald_wave_header.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordScreen({
    super.key,
    this.initialEmail = '',
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _emailController;
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _otpSent = false;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _inlineError;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startResendCooldown([int seconds = 45]) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _handleSendOtp() async {
    final email = _emailController.text.trim();
    final emailRegex = RegExp(r'^\w+([.-]?\w+)*@\w+([.-]?\w+)*(\.\w{2,3})+$');
    if (email.isEmpty || !emailRegex.hasMatch(email)) {
      setState(() => _inlineError = 'Please enter a valid registered email address.');
      return;
    }

    setState(() => _inlineError = null);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    Result<String>? res;

    final ok = await runWithRise(
      context,
      () async {
        res = await auth.requestPasswordResetOtp(email);
        return res?.isSuccess ?? false;
      },
      message: 'Sending verification code',
      showSuccess: false,
    );

    if (!mounted) return;
    if (ok && (res?.isSuccess ?? false)) {
      setState(() {
        _otpSent = true;
        _inlineError = null;
      });
      _startResendCooldown(45);
      final palette = AppPalette.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res?.dataOrNull ?? '6-digit verification code sent to your email.',
            style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
          ),
          backgroundColor: palette.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.border),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      setState(() {
        _inlineError = res?.failureOrNull?.message ?? 'Could not send verification code.';
      });
    }
  }

  Future<void> _handleResetPassword() async {
    final email = _emailController.text.trim();
    final otp = _otpController.text.trim();
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (otp.length != 6 || int.tryParse(otp) == null) {
      setState(() => _inlineError = 'Enter the 6-digit verification code from your email.');
      return;
    }
    if (newPass.length < 6) {
      setState(() => _inlineError = 'New password must be at least 6 characters.');
      return;
    }
    if (newPass != confirmPass) {
      setState(() => _inlineError = 'Passwords do not match.');
      return;
    }

    setState(() => _inlineError = null);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    Result<String>? res;

    final ok = await runWithRise(
      context,
      () async {
        res = await auth.resetPasswordWithOtp(
          email: email,
          otp: otp,
          newPassword: newPass,
        );
        return res?.isSuccess ?? false;
      },
      message: 'Updating password',
      showSuccess: true,
    );

    if (!mounted) return;
    if (ok && (res?.isSuccess ?? false)) {
      final palette = AppPalette.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password updated. Sign in with your new password.',
            style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
          ),
          backgroundColor: palette.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.border),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context, email);
    } else {
      setState(() {
        _inlineError = res?.failureOrNull?.message ?? 'Could not reset password.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: palette.background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final headerHeight = (constraints.maxHeight * 0.31).clamp(200.0, 252.0);
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: headerHeight,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: EmeraldWaveBackdrop(
                              heightFactor: 0.96,
                              highRightWave: false,
                            ),
                          ),
                          SafeArea(
                            bottom: false,
                            child: Stack(
                              children: [
                                Positioned(
                                  top: 6,
                                  left: 10,
                                  child: IconButton(
                                    onPressed: () => Navigator.maybePop(context),
                                    icon: const Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      // brand-surface
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                    tooltip: 'Back',
                                  ),
                                ),
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 18),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const RaqmifyBrandLogo(size: 58, showGlow: true),
                                        const SizedBox(height: 10),
                                        Text(
                                          _otpSent ? 'Verify & Reset' : 'Reset Password',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 23,
                                            fontWeight: FontWeight.w800,
                                            // brand-surface
                                            color: Colors.white,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _otpSent
                                              ? 'Enter the 6-digit code sent to your email'
                                              : 'We will email you a 6-digit verification code',
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            // brand-surface
                                            color: Colors.white.withValues(alpha: 0.8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(26, 20, 26, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!_otpSent) ...[
                            Text(
                              'Registered Email Address',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: palette.secondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              key: const Key('forgot_email_field'),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: TextStyle(color: palette.text),
                              decoration: const InputDecoration(
                                hintText: 'Enter your registered email',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            ),
                          ] else ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: palette.tealSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: palette.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Code sent to ${_emailController.text.trim()}',
                                    style: GoogleFonts.outfit(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: palette.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Check your inbox (and spam folder). The 6-digit code expires in 10 minutes.',
                                    style: GoogleFonts.outfit(
                                      fontSize: 12.5,
                                      color: palette.secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          minimumSize: const Size(48, 36),
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _otpSent = false;
                                            _otpController.clear();
                                            _inlineError = null;
                                          });
                                        },
                                        child: Text(
                                          'Change email',
                                          style: GoogleFonts.outfit(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: palette.secondary,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          minimumSize: const Size(48, 36),
                                        ),
                                        onPressed: _resendSeconds > 0 ? null : _handleSendOtp,
                                        child: Text(
                                          _resendSeconds > 0
                                              ? 'Resend in ${_resendSeconds}s'
                                              : 'Resend code',
                                          style: GoogleFonts.outfit(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: _resendSeconds > 0
                                                ? palette.secondary
                                                : palette.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            Text(
                              '6-Digit Verification Code',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: palette.secondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              key: const Key('forgot_otp_field'),
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 6,
                                color: palette.text,
                              ),
                              decoration: const InputDecoration(
                                hintText: '123456',
                                prefixIcon: Icon(Icons.pin_outlined),
                              ),
                            ),
                            const SizedBox(height: 16),

                            Text(
                              'New Password',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: palette.secondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              key: const Key('forgot_new_password_field'),
                              controller: _newPasswordController,
                              obscureText: _obscureNew,
                              style: TextStyle(color: palette.text),
                              decoration: InputDecoration(
                                hintText: 'At least 6 characters',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _obscureNew ? 'Show password' : 'Hide password',
                                  icon: Icon(
                                    _obscureNew
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                  onPressed: () => setState(() => _obscureNew = !_obscureNew),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            Text(
                              'Confirm New Password',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: palette.secondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              key: const Key('forgot_confirm_password_field'),
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirm,
                              style: TextStyle(color: palette.text),
                              decoration: InputDecoration(
                                hintText: 'Re-enter new password',
                                prefixIcon: const Icon(Icons.lock_reset_rounded),
                                suffixIcon: IconButton(
                                  tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
                                  icon: Icon(
                                    _obscureConfirm
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                  onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                                ),
                              ),
                            ),
                          ],

                          if (_inlineError != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: palette.error.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: palette.error.withValues(alpha: 0.35)),
                              ),
                              child: Text(
                                _inlineError!,
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: palette.error,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 26),

                          SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              key: Key(_otpSent ? 'reset_submit_button' : 'send_otp_button'),
                              onPressed: _otpSent ? _handleResetPassword : _handleSendOtp,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: palette.primary,
                                foregroundColor: palette.onPrimary,
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                _otpSent ? 'Reset Password' : 'Send Verification Code',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
