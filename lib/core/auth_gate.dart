import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/load_state.dart';
import '../screens/dashboard_screen.dart';
import '../screens/login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Future<void>? _initFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initFuture ??= Future.microtask(() async {
      if (!mounted) {
        return;
      }

      await context.read<AuthProvider>().initAuth();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initFuture,
      builder: (context, snapshot) {
        final authProvider = context.watch<AuthProvider>();

        if (authProvider.loadState == LoadState.initial ||
            authProvider.loadState == LoadState.loading) {
          return const _AuthLoadingScreen();
        }

        if (authProvider.loadState == LoadState.authenticated) {
          return const DashboardScreen();
        }

        if (authProvider.loadState == LoadState.unauthenticated ||
            authProvider.loadState == LoadState.error) {
          return const LoginScreen();
        }

        return const LoginScreen();
      },
    );
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Memeriksa sesi...'),
          ],
        ),
      ),
    );
  }
}
