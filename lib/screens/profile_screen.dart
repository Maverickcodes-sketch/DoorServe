import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/state_providers.dart';
import '../utils/app_theme.dart';
import '../widgets/premium_app_bar.dart';
import 'service_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.watch(authServiceProvider);

    return Scaffold(
      appBar: const PremiumAppBar(title: "My Profile"),
      body: StreamBuilder(
        stream: authService.userChanges,
        builder: (context, snapshot) {
          final user = snapshot.data;

          if (user == null) {
            // Not signed in
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.account_circle, size: 100, color: Colors.grey),
                    const SizedBox(height: 24),
                    const Text("You are not signed in", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 32),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 2,
                      ),
                      onPressed: () async {
                        final creds = await authService.signInWithGoogle();
                        if (creds == null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Sign-In failed or was cancelled")),
                          );
                        }
                      },
                      icon: const Icon(Icons.login, color: Colors.blue),
                      label: const Text("Sign In with Google", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            );
          }

          // Signed in
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundImage: user.photoURL != null ? NetworkImage(user.photoURL!) : const NetworkImage("https://randomuser.me/api/portraits/lego/1.jpg"),
                        ),
                        const SizedBox(height: 20),
                        Text(user.displayName ?? "User", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        Text(user.email ?? "", style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 8),
                        const Text("Pro Member", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 32),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 56),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const ServiceScreen()), (r) => false),
                          child: const Text("Book New Service", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _profileOption(Icons.history_rounded, "Service History"),
                _profileOption(Icons.payment_rounded, "Payment Methods"),
                _profileOption(Icons.settings_outlined, "Account Settings"),
                const SizedBox(height: 32),
                TextButton(
                  onPressed: () async {
                    await authService.signOut();
                  },
                  child: const Text("Sign Out", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _profileOption(IconData icon, String label) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: () {},
    );
  }
}
