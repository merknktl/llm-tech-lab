import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'app/app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e, stack) {
    debugPrint('Firebase.initializeApp hatası: $e\n$stack');
    runApp(_FirebaseInitErrorApp(message: e.toString()));
    return;
  }

  runApp(const GeziCuzdaniApp());
}

/// Web'te firebase_options eksik / appId hatalıysa beyaz ekran yerine mesaj gösterir.
class _FirebaseInitErrorApp extends StatelessWidget {
  const _FirebaseInitErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              'Firebase başlatılamadı.\n\n'
              'Web için Firebase Console\'da projeye bir Web uygulaması ekleyin; '
              'lib/firebase_options.dart içindeki `web` bölümündeki appId ve apiKey değerlerini güncelleyin.\n\n'
              'Veya: flutterfire configure\n\n'
              'Ayrıntı:\n$message',
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
          ),
        ),
      ),
    );
  }
}
