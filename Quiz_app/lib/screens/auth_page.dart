import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/quiz_api.dart';
import 'forgot_password_page.dart';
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
        user['accountRestored'] = data['accountRestored'] == true;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['token'].toString());
        await prefs.setString('userId', user['_id'].toString());
        await prefs.setString(
          'userName',
          user['name']?.toString() ?? 'Learner',
        );
        await prefs.setBool('isPremium', user['isPremium'] == true);
        final tokenBalance = int.tryParse(
          (user['tokenBalance'] ?? user['token_balance'])?.toString() ?? '',
        );
        if (tokenBalance != null) {
          await prefs.setInt('tokenBalance', tokenBalance);
        }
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
        setState(() => error = QuizApi.userMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _openForgotPassword() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ForgotPasswordPage(
          initialEmail: email.text.trim(),
          onCreateAccount: (address) {
            setState(() {
              isLogin = false;
              email.text = address;
              error = null;
              success = null;
            });
          },
        ),
      ),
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
