import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lspv/services/messaging_service.dart';
import 'providers/state_providers.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/user/user_dashboard_screen.dart';
import 'screens/provider/provider_dashboard_screen.dart';
import 'utils/app_theme.dart';
import 'services/firebase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.initialize();
  await MessagingService().init();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "DoorServe",
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user == null) {
          return const WelcomeScreen();
        }

        // Fetch and watch the user role
        final roleAsync = ref.watch(userRoleProvider);
        return roleAsync.when(
          data: (role) {
            if (role == 'provider') {
              return const ProviderDashboardScreen();
            } else if (role == 'user') {
              return const UserDashboardScreen();
            } else {
              // Role not set, route to Welcome to select a role or re-authenticate
              return const WelcomeScreen();
            }
          },
          loading: () => const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (err, stack) {
            debugPrint("Role check error: $err");
            return const WelcomeScreen();
          },
        );
      },
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (err, stack) {
        debugPrint("Auth changes error: $err");
        return const WelcomeScreen();
      },
    );
  }
}
