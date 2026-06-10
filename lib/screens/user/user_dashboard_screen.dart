import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../providers/state_providers.dart';
import '../../services/razorpay_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/premium_app_bar.dart';
import '../auth/welcome_screen.dart';
import '../profile_screen.dart';
import '../provider_screen.dart';

class UserDashboardScreen extends ConsumerStatefulWidget {
  const UserDashboardScreen({super.key});

  @override
  ConsumerState<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends ConsumerState<UserDashboardScreen> {
  int _currentIndex = 0;
  late RazorpayService _razorpayService;
  BookingModel? _pendingPaymentBooking;

  @override
  void initState() {
    super.initState();
    _razorpayService = RazorpayService(
      onSuccess: _handlePaymentSuccess,
      onFailure: _handlePaymentError,
    );
  }

  @override
  void dispose() {
    _razorpayService.dispose();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    if (_pendingPaymentBooking == null) return;
    final db = ref.read(databaseServiceProvider);
    
    // Create payment record
    final payment = PaymentModel(
      paymentId: response.paymentId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      bookingId: _pendingPaymentBooking!.bookingId,
      userId: _pendingPaymentBooking!.userId,
      providerId: _pendingPaymentBooking!.providerId,
      amount: _pendingPaymentBooking!.serviceFee,
      razorpayPaymentId: response.paymentId ?? '',
      paymentStatus: 'Success',
      paidAt: DateTime.now(),
    );

    try {
      await db.createPayment(payment);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Payment Successful!"), backgroundColor: Colors.green),
      );
    } catch (e) {
      debugPrint("Payment Recording Error: $e");
    } finally {
      setState(() => _pendingPaymentBooking = null);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment Failed: ${response.message}"), backgroundColor: Colors.red),
    );
    setState(() => _pendingPaymentBooking = null);
  }

  void _initiatePayment(BookingModel booking, ProviderModel provider) {
    setState(() => _pendingPaymentBooking = booking);
    _razorpayService.openCheckout(
      amount: provider.fee,
      name: "DoorServe Service",
      description: "Payment for ${booking.serviceName}",
      contact: provider.phone,
      email: provider.email,
    );
  }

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
      _buildExploreTab(),
      _buildBookingsTab(),
      _buildPaymentsTab(),
      _buildProfileTab(),
    ];

    return Scaffold(
      body: tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.explore_outlined), activeIcon: Icon(Icons.explore), label: "Explore"),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month_outlined), activeIcon: Icon(Icons.calendar_month), label: "Bookings"),
          BottomNavigationBarItem(icon: Icon(Icons.payment_outlined), activeIcon: Icon(Icons.payment), label: "Payments"),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }

  // --- TAB 1: EXPLORE SERVICES ---
  Widget _buildExploreTab() {

      return Scaffold(
        appBar: PremiumAppBar(
          title: "Explore Services",
          actions: [
            IconButton(
              icon: Icon(
                ref.watch(themeModeProvider) == ThemeMode.dark
                    ? Icons.light_mode
                    : Icons.dark_mode,
              ),
              onPressed: () {
                ref
                    .read(themeModeProvider.notifier)
                    .state =
                ref.read(themeModeProvider) == ThemeMode.dark
                    ? ThemeMode.light
                    : ThemeMode.dark;
              },
            ),
            IconButton(
              icon: const Icon(Icons.person_outline),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfileScreen(),
                  ),
                );
              },
            ),
          ],
        ),

        body: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: services.length,

          separatorBuilder: (_, __) => const SizedBox(height: 12),

          itemBuilder: (context, index) {
            final service = services[index];

            return Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),

                leading: Hero(
                  tag: service.name,
                  child: CircleAvatar(
                    radius: 30,
                    backgroundImage: NetworkImage(service.image),
                  ),
                ),

                title: Text(
                  service.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),

                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 18,
                ),

                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ProviderScreen(
                            service: service,
                          ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      );
    }

  // --- TAB 2: MY BOOKINGS ---
  Widget _buildBookingsTab() {
    final bookingsAsync = ref.watch(userBookingsProvider);
    final providersAsync = ref.watch(dynamicProvidersProvider);

    return Scaffold(
      appBar: const PremiumAppBar(title: "My Bookings"),
      body: bookingsAsync.when(
        data: (bookings) {
          if (bookings.isEmpty) {
            return const Center(child: Text("No bookings yet.", style: TextStyle(fontSize: 16, color: Colors.grey)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              final provider = providersAsync.value?.firstWhere((p) => p.uid == booking.providerId,
                  orElse: () => ProviderModel(
                        uid: booking.providerId,
                        name: "Service Provider",
                        email: "",
                        phone: "",
                        serviceCategory: booking.serviceName,
                        experienceYears: 0,
                        fee: booking.serviceFee,
                        location: "",
                        description: "",
                        profileImage: "",
                        rating: 4.5,
                        totalBookings: 0,
                        availabilityStatus: true,
                        createdAt: DateTime.now(),
                      ));

              final showCall = booking.bookingStatus == "Accepted";
              final showPay = booking.bookingStatus == "Accepted" && booking.paymentStatus == "Unpaid";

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
                          Text(
                            booking.serviceName,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                          _buildStatusBadge(booking.bookingStatus),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundImage: provider?.image != null && provider!.image.isNotEmpty
                                ? NetworkImage(provider.image)
                                : const NetworkImage("https://randomuser.me/api/portraits/lego/1.jpg"),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(provider?.name ?? "Service Provider", style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text("Scheduled: ${booking.selectedTimeSlot} (${booking.bookingDate.toLocal().toString().split(' ')[0]})",
                                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Fee: ₹${booking.serviceFee}", style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text("Payment: ${booking.paymentStatus}",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: booking.paymentStatus == "Paid" ? Colors.green : Colors.orange)),
                        ],
                      ),
                      if (showCall || showPay || booking.bookingStatus == "Pending") ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (booking.bookingStatus == "Pending")
                              TextButton(
                                onPressed: () async {
                                  await ref.read(databaseServiceProvider).updateBookingStatus(booking.bookingId, "Cancelled");
                                },
                                child: const Text("Cancel Booking", style: TextStyle(color: Colors.red)),
                              ),
                            if (showCall)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                onPressed: () async {
                                  final telUrl = Uri.parse("tel:${provider?.phone}");
                                  if (await canLaunchUrl(telUrl)) {
                                    await launchUrl(telUrl);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("Could not launch dialer")),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.phone),
                                label: const Text("Call Provider"),
                              ),
                            if (showPay) ...[
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                onPressed: () => _initiatePayment(booking, provider!),
                                icon: const Icon(Icons.payment),
                                label: const Text("Pay Now"),
                              ),
                            ],
                          ],
                        )
                      ]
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

  Widget _buildStatusBadge(String status) {
    Color color = Colors.grey;
    if (status == "Pending") color = Colors.orange;
    if (status == "Accepted") color = Colors.blue;
    if (status == "Rejected") color = Colors.red;
    if (status == "Cancelled") color = Colors.red.shade800;
    if (status == "Completed") color = Colors.green;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  // --- TAB 3: PAYMENT HISTORY ---
  Widget _buildPaymentsTab() {
    final authState = ref.watch(authStateProvider).value;

    if (authState == null) return const Center(child: CircularProgressIndicator());

    final paymentsListStream = ref.watch(databaseServiceProvider).streamUserPayments(authState.uid);

    return Scaffold(
      appBar: const PremiumAppBar(title: "Payment History"),
      body: StreamBuilder<List<PaymentModel>>(
        stream: paymentsListStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          final payments = snapshot.data ?? [];
          if (payments.isEmpty) {
            return const Center(child: Text("No payment history.", style: TextStyle(fontSize: 16, color: Colors.grey)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: payments.length,
            itemBuilder: (context, index) {
              final payment = payments[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: const CircleAvatar(
                    backgroundColor: Colors.greenAccent,
                    child: Icon(Icons.check, color: Colors.green),
                  ),
                  title: Text("Transaction ID: ${payment.razorpayPaymentId}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text("Date: ${payment.paidAt.toLocal().toString().split(' ')[0]}"),
                      Text("Status: ${payment.paymentStatus}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  trailing: Text(
                    "₹${payment.amount}",
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppColors.primary),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // --- TAB 4: PROFILE MANAGEMENT ---
  Widget _buildProfileTab() {
    final userAsync = ref.watch(currentUserProvider);
    final db = ref.read(databaseServiceProvider);
    final auth = ref.read(authServiceProvider);

    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    return Scaffold(
      appBar: const PremiumAppBar(title: "My Profile"),
      body: userAsync.when(
        data: (user) {
          if (user == null) return const Center(child: Text("Loading user details..."));
          nameController.text = user.name;
          phoneController.text = user.phone;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundImage: NetworkImage(user.profileImage),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          backgroundColor: AppColors.primary,
                          radius: 18,
                          child: IconButton(
                            icon: const Icon(Icons.edit, size: 16, color: Colors.white),
                            onPressed: () {
                              // Optional image selector edit can be here
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(user.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text(user.email, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 32),
                // Edit details form
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        TextField(
                          controller: nameController,
                          decoration: const InputDecoration(labelText: "Full Name", prefixIcon: Icon(Icons.person)),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: phoneController,
                          decoration: const InputDecoration(labelText: "Phone Number", prefixIcon: Icon(Icons.phone)),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 50),
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () async {
                            await db.updateUserProfile(user.uid, {
                              'name': nameController.text.trim(),
                              'phone': phoneController.text.trim(),
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Profile Updated!")),
                            );
                          },
                          child: const Text("Save Changes"),
                        )
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                TextButton.icon(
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
                )
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text("Error loading profile: $err")),
      ),
    );
  }
}
