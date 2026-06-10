import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../providers/state_providers.dart';
import '../../utils/app_theme.dart';
import '../../widgets/premium_app_bar.dart';
import '../auth/welcome_screen.dart';

class ProviderDashboardScreen extends ConsumerStatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  ConsumerState<ProviderDashboardScreen> createState() => _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends ConsumerState<ProviderDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Global notification listener for in-app alert banners
    ref.listen<AsyncValue<List<NotificationModel>>>(notificationsProvider, (prev, next) {
      if (next.hasValue && next.value != null && next.value!.isNotEmpty) {
        final latest = next.value!.first;
        if (latest.createdAt.isAfter(DateTime.now().subtract(const Duration(seconds: 10)))) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.notifications_active_rounded, color: Colors.amber, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(latest.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        Text(latest.body, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF1E1B4B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    });

    final tabs = [
      _buildRequestsTab(),
      _buildActiveBookingsTab(),
      _buildEarningsTab(),
      _buildSettingsTab(),
    ];

    return Scaffold(
      body: tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.pending_actions_outlined), activeIcon: Icon(Icons.pending_actions), label: "Requests"),
          BottomNavigationBarItem(icon: Icon(Icons.handyman_outlined), activeIcon: Icon(Icons.handyman), label: "Active Jobs"),
          BottomNavigationBarItem(icon: Icon(Icons.monetization_on_outlined), activeIcon: Icon(Icons.monetization_on), label: "Earnings"),
          BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), activeIcon: Icon(Icons.settings), label: "Settings"),
        ],
      ),
    );
  }

  // --- TAB 1: BOOKING REQUESTS ---
  Widget _buildRequestsTab() {
    final bookingsAsync = ref.watch(providerBookingsProvider);
    final db = ref.read(databaseServiceProvider);

    return Scaffold(
      appBar: const PremiumAppBar(title: "Booking Requests"),
      body: bookingsAsync.when(
        data: (bookings) {
          final pendingBookings = bookings.where((b) => b.bookingStatus == "Pending").toList();
          if (pendingBookings.isEmpty) {
            return const Center(child: Text("No pending requests.", style: TextStyle(fontSize: 16, color: Colors.grey)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pendingBookings.length,
            itemBuilder: (context, index) {
              final booking = pendingBookings[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(booking.serviceName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                          Text("₹${booking.serviceFee}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CustomerInfoWidget(userId: booking.userId),
                      const SizedBox(height: 8),
                      Text("Date & Time: ${booking.selectedTimeSlot} (${booking.bookingDate.toLocal().toString().split(' ')[0]})",
                          style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text("Location: ${booking.bookingLocation}", style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      if (booking.manualAddress != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          "Address: House #${booking.manualAddress!['houseNumber'] ?? ''}, ${booking.manualAddress!['street'] ?? ''}, ${booking.manualAddress!['area'] ?? ''}, ${booking.manualAddress!['city'] ?? ''} - ${booking.manualAddress!['pincode'] ?? ''}",
                          style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
                        ),
                      ],
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.red),
                              foregroundColor: Colors.red,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () async {
                              await db.updateBookingStatus(booking.bookingId, "Rejected");
                            },
                            child: const Text("Reject"),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () async {
                              await db.updateBookingStatus(booking.bookingId, "Accepted");
                            },
                            child: const Text("Accept Request"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text("Error: $err")),
      ),
    );
  }

  // --- TAB 2: ACTIVE JOBS (Accepted bookings list) ---
  Widget _buildActiveBookingsTab() {
    final bookingsAsync = ref.watch(providerBookingsProvider);
    final db = ref.read(databaseServiceProvider);

    return Scaffold(
      appBar: const PremiumAppBar(title: "Active Jobs"),
      body: bookingsAsync.when(
        data: (bookings) {
          final activeBookings = bookings.where((b) => b.bookingStatus == "Accepted").toList();
          if (activeBookings.isEmpty) {
            return const Center(child: Text("No active jobs.", style: TextStyle(fontSize: 16, color: Colors.grey)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: activeBookings.length,
            itemBuilder: (context, index) {
              final booking = activeBookings[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(booking.serviceName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: booking.paymentStatus == "Paid" ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                            child: Text(
                              booking.paymentStatus == "Paid" ? "Paid" : "Payment Pending",
                              style: TextStyle(color: booking.paymentStatus == "Paid" ? Colors.green : Colors.orange, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CustomerInfoWidget(userId: booking.userId),
                      const SizedBox(height: 8),
                      Text("Scheduled: ${booking.selectedTimeSlot} (${booking.bookingDate.toLocal().toString().split(' ')[0]})",
                          style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text("Location: ${booking.bookingLocation}", style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Dynamic call client
                          FutureBuilder<UserModel?>(
                            future: db.getUser(booking.userId),
                            builder: (context, snap) {
                              final user = snap.data;
                              return ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                onPressed: user != null && user.phone.isNotEmpty
                                    ? () async {
                                        final telUrl = Uri.parse("tel:${user.phone}");
                                        if (await canLaunchUrl(telUrl)) {
                                          await launchUrl(telUrl);
                                        } else {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text("Could not launch dialer")),
                                          );
                                        }
                                      }
                                    : null,
                                icon: const Icon(Icons.phone),
                                label: const Text("Call Client"),
                              );
                            },
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                            onPressed: () async {
                              await db.updateBookingStatus(booking.bookingId, "Completed");
                            },
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text("Complete Service"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text("Error: $err")),
      ),
    );
  }

  // --- TAB 3: EARNINGS MODULE ---
  Widget _buildEarningsTab() {
    final authState = ref.watch(authStateProvider).value;
    if (authState == null) return const Center(child: CircularProgressIndicator());

    final earningsStream = ref.watch(databaseServiceProvider).streamProviderEarnings(authState.uid);
    final db = ref.read(databaseServiceProvider);

    return Scaffold(
      appBar: const PremiumAppBar(title: "Earnings Dashboard"),
      body: StreamBuilder<List<PaymentModel>>(
        stream: earningsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          final payments = snapshot.data ?? [];
          final totalEarnings = payments.fold<double>(0, (sum, p) => sum + p.amount);

          return Column(
            children: [
              // Beautiful Earnings Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 8)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("TOTAL EARNINGS", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                    const SizedBox(height: 8),
                    Text("₹${totalEarnings.toStringAsFixed(2)}", style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Payouts Completed: ${payments.length}", style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        const Icon(Icons.trending_up, color: Colors.greenAccent),
                      ],
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text("Earnings History", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              Expanded(
                child: payments.isEmpty
                    ? const Center(child: Text("No earnings recorded yet.", style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: payments.length,
                        itemBuilder: (context, index) {
                          final payment = payments[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primary.withOpacity(0.1),
                                child: const Icon(Icons.call_received, color: AppColors.primary),
                              ),
                              title: FutureBuilder<UserModel?>(
                                future: db.getUser(payment.userId),
                                builder: (context, uSnap) => Text(
                                  uSnap.data?.name ?? "Customer",
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              subtitle: Text("Date: ${payment.paidAt.toLocal().toString().split(' ')[0]}"),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text("₹${payment.amount}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.green)),
                                  const Text("Success", style: TextStyle(fontSize: 10, color: Colors.grey)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- TAB 4: PROFILE MANAGEMENT & SETTINGS ---
  Widget _buildSettingsTab() {
    final providerAsync = ref.watch(currentProviderProfileProvider);
    final db = ref.read(databaseServiceProvider);
    final auth = ref.read(authServiceProvider);

    final nameController = TextEditingController();
    final expController = TextEditingController();
    final feeController = TextEditingController();
    final locController = TextEditingController();
    final descController = TextEditingController();
    final photoController = TextEditingController();

    return Scaffold(
      appBar: const PremiumAppBar(title: "Settings & Profile"),
      body: providerAsync.when(
        data: (provider) {
          if (provider == null) return const Center(child: Text("Loading profile..."));
          nameController.text = provider.name;
          expController.text = provider.experienceYears.toString();
          feeController.text = provider.fee.toString();
          locController.text = provider.location;
          descController.text = provider.description;
          photoController.text = provider.profileImage;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Availability Toggle Row
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Availability Status", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text(provider.availabilityStatus ? "You are online to receive bookings" : "You are busy/away",
                                style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                        Switch(
                          value: provider.availabilityStatus,
                          activeColor: Colors.green,
                          onChanged: (val) async {
                            await db.updateProviderProfile(provider.uid, {
                              'availabilityStatus': val,
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Form Card
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Update Professional Profile", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary)),
                        const SizedBox(height: 16),
                        TextField(
                          controller: nameController,
                          decoration: const InputDecoration(labelText: "Full Name", prefixIcon: Icon(Icons.person)),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: expController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: "Experience (Years)"),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: feeController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: "Service Fee (₹)"),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: locController,
                          decoration: const InputDecoration(labelText: "Location (City)", prefixIcon: Icon(Icons.location_on)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: descController,
                          maxLines: 3,
                          decoration: const InputDecoration(labelText: "Description", prefixIcon: Icon(Icons.description)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: photoController,
                          decoration: const InputDecoration(labelText: "Profile Image URL", prefixIcon: Icon(Icons.image)),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () async {
                            await db.updateProviderProfile(provider.uid, {
                              'name': nameController.text.trim(),
                              'experienceYears': int.tryParse(expController.text.trim()) ?? provider.experienceYears,
                              'fee': double.tryParse(feeController.text.trim()) ?? provider.fee,
                              'location': locController.text.trim(),
                              'description': descController.text.trim(),
                              'profileImage': photoController.text.trim(),
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Profile Settings Saved!")),
                            );
                          },
                          child: const Text("Save Settings"),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Center(
                  child: TextButton.icon(
                    onPressed: () async {
                      await auth.signOut();
                      if (context.mounted) {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                          (route) => false,
                        );
                      }
                    },
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text("Sign Out", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text("Error: $err")),
      ),
    );
  }
}

// Helper customer details loader widget
class CustomerInfoWidget extends ConsumerWidget {
  final String userId;
  const CustomerInfoWidget({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userFuture = ref.watch(databaseServiceProvider).getUser(userId);
    return FutureBuilder<UserModel?>(
      future: userFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 1.5));
        }
        final user = snapshot.data;
        return Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: user != null && user.profileImage.isNotEmpty
                  ? NetworkImage(user.profileImage)
                  : const NetworkImage("https://randomuser.me/api/portraits/lego/1.jpg"),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user?.name ?? "Customer", style: const TextStyle(fontWeight: FontWeight.bold)),
                if (user != null && user.phone.isNotEmpty)
                  Text("Phone: ${user.phone}", style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ],
        );
      },
    );
  }
}
