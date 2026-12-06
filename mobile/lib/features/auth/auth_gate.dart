import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/willow_api.dart';
import '../onboarding/onboarding_screen.dart';
import '../shell/main_shell.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.instance.authChanges,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.data == null) return const LoginScreen();
        return _ProfileGate(key: ValueKey(snap.data!.uid));
      },
    );
  }
}

class _ProfileGate extends StatefulWidget {
  const _ProfileGate({super.key});

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  late Future<bool> _onboarded = _check();

  Future<bool> _check() async {
    try {
      final profile = await WillowApi.instance.getProfile();
      return profile['onboardingComplete'] == true;
    } catch (_) {
      final user = AuthService.instance.currentUser!;
      try {
        await WillowApi.instance.createProfile(
          name: user.displayName ?? 'Friend',
          email: user.email ?? '',
        );
      } catch (_) {
        return true;
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _onboarded,
      builder: (context, snap) {
        if (!snap.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        if (snap.data == true) return const MainShell();
        return OnboardingScreen(onDone: () => setState(() {
              _onboarded = Future.value(true);
            }));
      },
    );
  }
}