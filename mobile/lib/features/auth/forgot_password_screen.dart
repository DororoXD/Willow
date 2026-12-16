import 'package:flutter/material.dart';

import '../../services/auth_service.dart';

/// Triggers Firebase's default email-based password reset (FR-11).
class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _busy = false;
  String? _message;

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await AuthService.instance.sendPasswordReset(_email.text.trim());
      _message = 'If an account exists for that email, a reset link is on its way.';
    } catch (e) {
      _message = AuthService.messageFor(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(context).padding.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text("Enter your email and we'll send you a link to reset your password."),
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy ? null : _send, child: const Text('Send reset link')),
            if (_message != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(_message!)),
          ],
        ),
      ),
    );
  }
}
