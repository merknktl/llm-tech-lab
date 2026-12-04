import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/domain/entities/app_user.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/home/presentation/pages/home_shell.dart';

class GeziCuzdaniApp extends StatefulWidget {
  const GeziCuzdaniApp({super.key});

  @override
  State<GeziCuzdaniApp> createState() => _GeziCuzdaniAppState();
}

class _GeziCuzdaniAppState extends State<GeziCuzdaniApp> {
  void _handleLogout() {
    FirebaseAuth.instance.signOut();
  }

  AppUser _mapFirebaseUser(User user) {
    final email = user.email ?? '';
    final fallbackName = email.split('@').first;

    return AppUser(
      name: (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : _toTitleCase(fallbackName.isEmpty ? 'Gezgin' : fallbackName),
      email: email,
    );
  }

  String _toTitleCase(String value) {
    final clean = value.replaceAll('.', ' ').replaceAll('_', ' ');
    return clean
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gezi Cüzdanı',
      theme: AppTheme.light,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final firebaseUser = snapshot.data;

          if (firebaseUser == null) {
            return const LoginPage();
          }

          return HomeShell(
            user: _mapFirebaseUser(firebaseUser),
            onLogout: _handleLogout,
          );
        },
      ),
    );
  }
}
