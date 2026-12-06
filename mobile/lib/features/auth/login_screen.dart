import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/willow_tree.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      setState(() => _error = AuthService.messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---- Dark willow header ----
              Container(
                height: 330,
                decoration: const BoxDecoration(
                  color: WillowColors.forest,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Stack(
                    children: [
                      const Positioned(
                        left: 24,
                        top: 4,
                        child: Text(
                          'willow',
                          style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Positioned.fill(
                        top: 50,
                        child: const WillowTree(stage: 4, height: 240),
                      ),
                    ],
                  ),
                ),
              ),

              // ---- Form ----
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Grow your day,\ngently.', style: text.headlineMedium),
                    const SizedBox(height: 4),
                    const Text('Log in to water your willow.', style: TextStyle(color: WillowColors.moss)),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        hintText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                      validator: (v) => v != null && v.contains('@') ? null : 'Enter a valid email',
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _password,
                      obscureText: !_showPassword,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        hintText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: _showPassword ? 'Hide password' : 'Show password',
                              icon: Icon(
                                _showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                color: WillowColors.moss,
                              ),
                              onPressed: () => setState(() => _showPassword = !_showPassword),
                            ),
                            TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => ForgotPasswordScreen(initialEmail: _email.text)),
                              ),
                              child: const Text('Forgot?'),
                            ),
                          ],
                        ),
                      ),
                      validator: (v) => v != null && v.isNotEmpty ? null : 'Enter your password',
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_error!, style: const TextStyle(color: WillowColors.rose)),
                      ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () {
                              if (!_form.currentState!.validate()) return;
                              _run(() => AuthService.instance.signIn(
                                    email: _email.text.trim(),
                                    password: _password.text,
                                  ));
                            },
                      child: _busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Log in'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _run(AuthService.instance.signInWithGoogle),
                      icon: const Text('G',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF4285F4))),
                      label: const Text('Continue with Google'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () =>
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupScreen())),
                      child: const Text.rich(
                        TextSpan(
                          text: 'New here? ',
                          style: TextStyle(color: WillowColors.moss),
                          children: [
                            TextSpan(
                              text: 'Create an account',
                              style: TextStyle(color: WillowColors.forest, fontWeight: FontWeight.w700),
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
      ),
    );
  }
}
