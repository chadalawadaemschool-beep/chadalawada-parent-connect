import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/school_config.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/school_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneFormKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  bool _isStaffMode = false;
  bool _codeSent = false;
  String? _errorText;
  String? _infoText;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _onPhoneSubmit() async {
    setState(() {
      _errorText = null;
      _infoText = null;
    });
    if (!_phoneFormKey.currentState!.validate()) return;

    final auth = context.read<AuthService>();

    // Parents log in directly with their mobile number (no OTP required).
    if (!_isStaffMode) {
      final result = await auth.signInParentWithPhoneOnly(_phoneController.text);
      if (!mounted) return;
      if (!result.success) {
        setState(() => _errorText = result.errorMessage);
      }
      return;
    }

    // Teacher / Staff login requires OTP verification.
    await auth.sendOtp(
      rawPhone: _phoneController.text,
      isStaffLogin: true,
      onCodeSent: (verificationId, isDemo) {
        if (!mounted) return;
        setState(() {
          _codeSent = true;
          _infoText = isDemo
              ? 'Verification ready. Enter your 6-digit OTP to continue.'
              : 'A 6-digit OTP has been sent via SMS to ${Validators.normalizePhone(_phoneController.text)}.';
        });
      },
      onError: (err) {
        if (!mounted) return;
        setState(() => _errorText = err);
      },
      onAutoSignedIn: (_) {
        // Root Consumer switches directly to MainShell.
      },
    );
  }

  Future<void> _sendOtp() async => _onPhoneSubmit();

  Future<void> _verifyOtp() async {
    setState(() => _errorText = null);
    if (!_otpFormKey.currentState!.validate()) return;

    final auth = context.read<AuthService>();
    final result = await auth.verifyOtp(otpCode: _otpController.text);
    if (!mounted) return;
    if (!result.success) {
      setState(() => _errorText = result.errorMessage);
    }
  }

  void _resetToPhoneEntry() {
    setState(() {
      _codeSent = false;
      _otpController.clear();
      _errorText = null;
      _infoText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: SchoolLogo(size: 88)),
                  const SizedBox(height: 16),
                  const Text(
                    SchoolConfig.schoolName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    SchoolConfig.shortAppName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.lightBlue,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Parent / Teacher-Staff Segmented Switch
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppTheme.softBlue,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.skyBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _RoleTabButton(
                            label: 'Parent Login',
                            icon: Icons.family_restroom_rounded,
                            selected: !_isStaffMode,
                            onTap: () {
                              if (_isStaffMode) {
                                setState(() {
                                  _isStaffMode = false;
                                  _codeSent = false;
                                  _otpController.clear();
                                  _errorText = null;
                                  _infoText = null;
                                });
                              }
                            },
                          ),
                        ),
                        Expanded(
                          child: _RoleTabButton(
                            label: 'Teacher / Staff',
                            icon: Icons.badge_rounded,
                            selected: _isStaffMode,
                            onTap: () {
                              if (!_isStaffMode) {
                                setState(() {
                                  _isStaffMode = true;
                                  _codeSent = false;
                                  _otpController.clear();
                                  _errorText = null;
                                  _infoText = null;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isStaffMode
                                ? 'Authorized Staff Sign In'
                                : 'Welcome, Parent',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isStaffMode
                                ? 'Sign in with your authorized school mobile number and OTP to access Student Admissions.'
                                : 'Enter your mobile number to continue directly. No password or OTP needed.',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppTheme.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 18),

                          if (!_codeSent)
                            Form(
                              key: _phoneFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextFormField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[\d+\s\-]'),
                                      ),
                                      LengthLimitingTextInputFormatter(15),
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Registered Mobile Number',
                                      hintText: 'e.g. 9876543210',
                                      prefixIcon: Icon(
                                        Icons.phone_android_rounded,
                                        color: AppTheme.navy,
                                      ),
                                      prefixText: '+91 ',
                                    ),
                                    validator: (v) => Validators.phone(v),
                                    onFieldSubmitted: (_) => _onPhoneSubmit(),
                                  ),
                                  const SizedBox(height: 18),
                                  ElevatedButton.icon(
                                    onPressed: auth.isBusy ? null : _onPhoneSubmit,
                                    icon: auth.isBusy
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Icon(
                                            _isStaffMode
                                                ? Icons.sms_rounded
                                                : Icons.login_rounded,
                                            size: 20,
                                          ),
                                    label: Text(
                                      auth.isBusy
                                          ? (_isStaffMode ? 'Sending OTP...' : 'Signing in...')
                                          : (_isStaffMode ? 'SEND OTP' : 'LOGIN'),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Form(
                              key: _otpFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.softBlue,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.phone_rounded,
                                          size: 18,
                                          color: AppTheme.navy,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            auth.pendingPhone ?? '',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.navy,
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: auth.isBusy
                                              ? null
                                              : _resetToPhoneEntry,
                                          child: const Text('Change'),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _otpController,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      letterSpacing: 8,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navy,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(6),
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Enter 6-Digit OTP',
                                      hintText: '• • • • • •',
                                    ),
                                    validator: Validators.otp,
                                    onFieldSubmitted: (_) => _verifyOtp(),
                                  ),
                                  const SizedBox(height: 18),
                                  ElevatedButton.icon(
                                    onPressed: auth.isBusy ? null : _verifyOtp,
                                    icon: auth.isBusy
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.verified_user_rounded,
                                            size: 20,
                                          ),
                                    label: Text(
                                      auth.isBusy
                                          ? 'Verifying...'
                                          : 'VERIFY & CONTINUE',
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextButton.icon(
                                    onPressed: auth.isBusy ? null : _sendOtp,
                                    icon: const Icon(
                                      Icons.refresh_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Resend OTP'),
                                  ),
                                ],
                              ),
                            ),

                          if (_infoText != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.successSoft,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF86EFAC)),
                              ),
                              child: Text(
                                _infoText!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.success,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],

                          if (_errorText != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.dangerSoft,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFFCA5A5)),
                              ),
                              child: Text(
                                _errorText!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.danger,
                                  fontWeight: FontWeight.w500,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),
                  const Text(
                    'Official School WhatsApp: ${SchoolConfig.officialWhatsAppDisplay}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleTabButton extends StatelessWidget {
  const _RoleTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.navy : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? Colors.white : AppTheme.navy,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppTheme.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
