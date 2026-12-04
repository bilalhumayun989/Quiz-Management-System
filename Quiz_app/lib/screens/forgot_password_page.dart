import 'package:flutter/material.dart';

import '../core/quiz_api.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_lockup.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({
    super.key,
    required this.initialEmail,
    required this.onCreateAccount,
  });

  final String initialEmail;
  final ValueChanged<String> onCreateAccount;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  late final email = TextEditingController(text: widget.initialEmail);
  final code = TextEditingController();
  final newPassword = TextEditingController();
  final confirmPassword = TextEditingController();
  bool codeRequested = false;
  bool accountNotFound = false;
  bool completed = false;
  bool loading = false;
  String? error;
  String? message;

  @override
  void dispose() {
    email.dispose();
    code.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final address = email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address)) {
      setState(() => error = 'Enter a valid email address.');
      return;
    }

    setState(() {
      loading = true;
      error = null;
      message = null;
      accountNotFound = false;
    });
    try {
      final result = await QuizApi.post('/api/auth/forgot-password', {
        'email': address,
      });
      if (!mounted) return;
      setState(() {
        codeRequested = true;
        message = result['message']?.toString() ??
            'If an account uses that email, a reset code has been sent.';
      });
    } catch (e) {
      if (!mounted) return;
      final details = e.toString().replaceFirst('Exception: ', '');
      final lowerDetails = details.toLowerCase();
      final cannotConnect = lowerDetails.contains('xmlhttprequest') ||
          lowerDetails.contains('connection timed out') ||
          lowerDetails.contains('failed to fetch');
      setState(() {
        accountNotFound = lowerDetails.contains('no account found');
        error = cannotConnect
            ? 'Can’t reach the password reset server. Check that the server is running and try again.'
            : details;
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!RegExp(r'^\d{6}$').hasMatch(code.text.trim())) {
      setState(() => error = 'Enter the 6-digit code from your email.');
      return;
    }
    if (newPassword.text.length < 6) {
      setState(
          () => error = 'Use at least 6 characters for your new password.');
      return;
    }
    if (newPassword.text != confirmPassword.text) {
      setState(() => error = 'Passwords do not match.');
      return;
    }

    setState(() {
      loading = true;
      error = null;
      message = null;
    });
    try {
      final result = await QuizApi.post('/api/auth/reset-password', {
        'email': email.text.trim(),
        'code': code.text.trim(),
        'password': newPassword.text,
      });
      if (!mounted) return;
      setState(() {
        completed = true;
        message = result['message']?.toString() ??
            'Password reset successfully. You can now sign in.';
      });
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _createAccount() {
    final address = email.text.trim();
    Navigator.of(context).pop();
    widget.onCreateAccount(address);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFFFF8EC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFFF8EC),
          foregroundColor: ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: ink, width: 1.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BrandLockup(),
                      const SizedBox(height: 22),
                      Text(
                        completed ? 'Password updated' : 'Reset your password',
                        style: const TextStyle(
                          color: ink,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        completed
                            ? 'Your password has been changed. Sign in with your new password.'
                            : 'Enter the email address on your account and we’ll send you a reset code.',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (!completed) ...[
                        TextField(
                          controller: email,
                          enabled: !codeRequested && !loading,
                          onChanged: (_) {
                            if (accountNotFound || error != null) {
                              setState(() {
                                accountNotFound = false;
                                error = null;
                              });
                            }
                          },
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: _resetInputDecoration('Email address'),
                        ),
                        if (codeRequested) ...[
                          const SizedBox(height: 13),
                          TextField(
                            controller: code,
                            enabled: !loading,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration:
                                _resetInputDecoration('6-digit email code')
                                    .copyWith(counterText: ''),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: newPassword,
                            enabled: !loading,
                            obscureText: true,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: _resetInputDecoration('New password'),
                          ),
                          const SizedBox(height: 13),
                          TextField(
                            controller: confirmPassword,
                            enabled: !loading,
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) {
                              if (!loading) _resetPassword();
                            },
                            decoration:
                                _resetInputDecoration('Confirm password'),
                          ),
                        ],
                      ],
                      if (message != null) ...[
                        const SizedBox(height: 14),
                        _Notice(
                            message: message!, color: const Color(0xFF82D98A)),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 14),
                        _Notice(
                            message: error!, color: const Color(0xFFFFD8D8)),
                      ],
                      if (accountNotFound) ...[
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: loading ? null : _createAccount,
                          style: TextButton.styleFrom(foregroundColor: ink),
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label:
                              const Text('Create an account with this email'),
                        ),
                      ],
                      if (completed) ...[
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: FilledButton.styleFrom(
                              backgroundColor: ink,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Back to sign in',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ] else if (!accountNotFound) ...[
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: loading
                                ? null
                                : codeRequested
                                    ? _resetPassword
                                    : _sendCode,
                            style: FilledButton.styleFrom(
                              backgroundColor: ink,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: loading
                                ? const SizedBox(
                                    width: 21,
                                    height: 21,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    codeRequested
                                        ? 'Reset password'
                                        : 'Send reset code',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, required this.color});

  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: ink, width: 1),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          message,
          style: const TextStyle(color: ink, fontSize: 13, height: 1.3),
        ),
      );
}

InputDecoration _resetInputDecoration(String label) => InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: ink, fontSize: 13),
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFFFF8EC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ink, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: violet, width: 1.6),
      ),
    );
