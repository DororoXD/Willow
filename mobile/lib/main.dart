import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
// Placeholder until you run `flutterfire configure` inside the mobile/ folder,
// which overwrites it with your project's real settings.
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    runApp(_FirebaseSetupNeeded(error: e));
    return;
  }
  runApp(const WillowApp());
}

/// Shown instead of crashing when Firebase hasn't been configured yet.
class _FirebaseSetupNeeded extends StatelessWidget {
  const _FirebaseSetupNeeded({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Firebase setup needed',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'In a terminal inside the mobile/ folder, run:\n\n'
                  '  dart pub global activate flutterfire_cli\n'
                  '  flutterfire configure\n\n'
                  'then restart the app. See README.md step 3.',
                ),
                const SizedBox(height: 16),
                Text('$error', style: const TextStyle(color: Colors.red)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
