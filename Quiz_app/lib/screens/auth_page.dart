import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/quiz_api.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_lockup.dart';
import '../widgets/common_widgets.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.onSuccess, this.initialIsLogin = true});
  final Future<void> Function(Map<String, dynamic>) onSuccess;
  final bool initialIsLogin;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool isLogin = true;
  bool showPassword = false;
  bool loading = false;
  String? error;
  String? success;
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();

  @override
  void initState() {
    super.initState();
    isLogin = widget.initialIsLogin;
  }

  Future<void> _submit() async {
    if (email.text.trim().isEmpty ||
        password.text.isEmpty ||
        (!isLogin && name.text.trim().isEmpty)) {
      setState(() => error = 'Please complete all required fields.');
      return;
    }
    setState(() {
      loading = true;
      error = null;
      success = null;
    });
    try {
      if (isLogin) {
        final data = await QuizApi.post('/api/auth/login', {
          'email': email.text.trim(),
          'password': password.text,
        });
        final user = Map<String, dynamic>.from(data['user'] as Map);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['token'].toString());
        await prefs.setString('userId', user['_id'].toString());
        await prefs.setString(
          'userName',
          user['name']?.toString() ?? 'Learner',
        );
        await widget.onSuccess(user);
        if (mounted) Navigator.of(context).pop();
      } else {
        await QuizApi.post('/api/auth/signup', {
          'name': name.text.trim(),
          'email': email.text.trim(),
          'password': password.text,
        });
        if (mounted)
          setState(() {
            isLogin = true;
            success = 'Account created. Sign in to continue.';
          });
      }
    } catch (e) {
      if (mounted)
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _openForgotPassword() async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(initialEmail: email.text.trim()),
    );
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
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
        onPressed: () => Navigator.pop(context),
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
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(16)),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BrandLockup(),
            const SizedBox(height: 20),
            Text(
              isLogin ? 'Welcome back' : 'Create your account',
              style: const TextStyle(
                color: ink,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              isLogin
                  ? 'Sign in to pick up where you left off.'
                  : 'Join ExamPrep and start learning your way.',
              style: const TextStyle(color: muted, fontSize: 14),
            ),
            const SizedBox(height: 20),
            if (!isLogin) ...[
              AuthField(
                label: 'Name',
                hint: 'Your name',
                icon: Icons.person_outline_rounded,
                controller: name,
              ),
              const SizedBox(height: 15),
            ],
            AuthField(
              label: 'Email',
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              controller: email,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 15),
            AuthField(
              label: 'Password',
              hint: 'At least 6 characters',
              icon: Icons.lock_outline_rounded,
              controller: password,
              obscure: !showPassword,
              suffix: IconButton(
                onPressed: () => setState(() => showPassword = !showPassword),
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: ink,
                  size: 20,
                ),
              ),
            ),
            if (isLogin)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: loading ? null : _openForgotPassword,
                  child: const Text('Forgot password?'),
                ),
              ),
            const SizedBox(height: 15),
            if (error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: const Color(0xFFFFD8D8), border: Border.all(color: ink), borderRadius: BorderRadius.circular(8)),
                child: Text(error!, style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            if (success != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: const Color(0xFFAEF2B0), border: Border.all(color: ink), borderRadius: BorderRadius.circular(8)),
                child: Text(success!, style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: loading ? null : _submit,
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
                        isLogin ? 'Sign in' : 'Create account',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 0,
              runSpacing: 0,
              children: [
                Text(
                  isLogin ? 'New to ExamPrep? ' : 'Already have an account? ',
                  style: const TextStyle(color: muted),
                ),
                TextButton(
                  onPressed: () => setState(() => isLogin = !isLogin),
                  style: TextButton.styleFrom(
                    foregroundColor: ink,
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    minimumSize: const Size(0, 36),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    isLogin ? 'Create account' : 'Sign in',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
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

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final email = TextEditingController(text: widget.initialEmail);
  final code = TextEditingController();
  final newPassword = TextEditingController();
  final confirmPassword = TextEditingController();
  bool codeRequested = false;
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
    });
    try {
      final result = await QuizApi.post('/api/auth/forgot-password', {
        'email': address,
      });
      if (mounted) {
        setState(() {
          codeRequested = true;
          message = result['message']?.toString() ??
              'If an account uses that email, a reset code has been sent.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (newPassword.text.length < 6) {
      setState(() => error = 'Use at least 6 characters for your new password.');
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
      if (mounted) {
        setState(() {
          completed = true;
          message = result['message']?.toString() ?? 'Password reset successfully.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: const Color(0xFFFFF8EC),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: ink, width: 1.4),
        ),
        title: const Text(
          'Reset password',
          style: TextStyle(color: ink, fontWeight: FontWeight.w900),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: email,
                enabled: !codeRequested && !loading,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: _resetFieldDecoration('Email address'),
              ),
              if (codeRequested && !completed) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: code,
                  enabled: !loading,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: _resetFieldDecoration('6-digit email code'),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: newPassword,
                  enabled: !loading,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: _resetFieldDecoration('New password'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmPassword,
                  enabled: !loading,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (!loading) _resetPassword();
                  },
                  decoration: _resetFieldDecoration('Confirm password'),
                ),
              ],
              if (message != null) ...[
                const SizedBox(height: 10),
                Text(message!, style: const TextStyle(color: Color(0xFF287A3C))),
              ],
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(error!, style: const TextStyle(color: Color(0xFFB42318))),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: loading ? null : () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: ink),
            child: Text(completed ? 'Close' : 'Cancel'),
          ),
          if (!completed)
            FilledButton(
              onPressed: loading
                  ? null
                  : codeRequested
                      ? _resetPassword
                      : _sendCode,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFD43B),
                foregroundColor: ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                loading
                    ? 'Please wait...'
                    : codeRequested
                        ? 'Reset password'
                        : 'Send code',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
        ],
      );
}

InputDecoration _resetFieldDecoration(String label) => InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: ink),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: ink, width: .9),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: violet, width: 1.5),
      ),
    );
