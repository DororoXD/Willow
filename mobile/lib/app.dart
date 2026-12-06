import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'features/auth/auth_gate.dart';

class WillowApp extends StatelessWidget {
  const WillowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Willow',
      debugShowCheckedModeBanner: false,
      theme: WillowTheme.light(),
      // Paint the mint gradient once behind every route. Scaffolds are transparent by
      // default (see theme); dark screens set their own backgroundColor.
      builder: (context, child) => DecoratedBox(
        decoration: const BoxDecoration(gradient: WillowTheme.background),
        child: child,
      ),
      home: const AuthGate(),
    );
  }
}
