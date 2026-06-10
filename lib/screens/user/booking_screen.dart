import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../models/models.dart';
import '../../providers/state_providers.dart';
import '../../services/razorpay_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/premium_app_bar.dart';

class BookingScreen extends ConsumerStatefulWidget {
  final ProviderModel provider;
  const BookingScreen({super.key, required this.provider});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String? _selectedTimeSlot;

  // Location variables
  bool _fetchingLocation = false;
  String? _fetchedLocationCoordinates;
  String? _fetchedLocationAddress;

  // Manual address controllers
  final _houseNoController = TextEditingController();
  final _streetController = TextEditingController();
  final _areaController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();

  // Payment variables
  late RazorpayService _razorpayService;
  bool _isProcessing = false;
  BookingModel? _pendingBooking;

  final List<String> _timeSlots = [
    "09:00 AM",
    "11:00 AM",
    "01:00 PM",
    "03:00 PM",
    "05:00 PM",
    "07:00 PM",
  ];

  @override
  void initState() {
    super.initState();
    _razorpayService = RazorpayService(
      onSuccess: _handlePaymentSuccess,
      onFailure: _handlePaymentFailure,
      onExternalWallet: _handleExternalWallet,
    );
  }

  @override
  void dispose() {
    _houseNoController.dispose();
    _streetController.dispose();
    _areaController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _razorpayService.dispose();
    super.dispose();
  }

  Future<void> _fetchCurrentLocation() async {
    setState(() {
      _fetchingLocation = true;
      _fetchedLocationCoordinates = null;
      _fetchedLocationAddress = null;
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw "Location permissions are denied.";
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw "Location permissions are permanently denied.";
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final coordinates =
          "Lat: ${position.latitude.toStringAsFixed(4)}, Long: ${position.longitude.toStringAsFixed(4)}";

      String address = "Coordinates fetched successfully.";
      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          address =
              "${p.street ?? ''}, ${p.subLocality ?? ''}, ${p.locality ?? ''}, ${p.postalCode ?? ''}";
        }
      } catch (geocodingError) {
        debugPrint("Reverse geocoding error: $geocodingError");
      }

      setState(() {
        _fetchedLocationCoordinates = coordinates;
        _fetchedLocationAddress = address;
        _fetchingLocation = false;
      });
    } catch (e) {
      setState(() => _fetchingLocation = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error fetching location: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    debugPrint("Payment Success: ${response.paymentId}");

    if (_pendingBooking == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Payment confirmed, but booking data is missing!"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _completeBooking(response.paymentId ?? '');
  }

  void _handlePaymentFailure(PaymentFailureResponse response) {
    debugPrint("Payment Error: ${response.code} - ${response.message}");

    setState(() => _isProcessing = false);
    _pendingBooking = null;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Payment failed: ${response.message}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint("External Wallet: ${response.walletName}");

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Using ${response.walletName} wallet")),
      );
    }
  }

  Future<void> _completeBooking(String razorpayPaymentId) async {
    if (_pendingBooking == null) return;

    final db = ref.read(databaseServiceProvider);
    final authState = ref.read(authStateProvider).value;

    try {
      // Create booking with Paid status
      final paidBooking = BookingModel(
        bookingId: _pendingBooking!.bookingId,
        userId: _pendingBooking!.userId,
        providerId: _pendingBooking!.providerId,
        serviceName: _pendingBooking!.serviceName,
        bookingDate: _pendingBooking!.bookingDate,
        selectedTimeSlot: _pendingBooking!.selectedTimeSlot,
        serviceFee: _pendingBooking!.serviceFee,
        bookingLocation: _pendingBooking!.bookingLocation,
        manualAddress: _pendingBooking!.manualAddress,
        bookingStatus: "Pending",
        paymentStatus: "Paid",
        createdAt: _pendingBooking!.createdAt,
      );

      await db.createBooking(paidBooking);

      // Create payment record
      final paymentId = "PAY-${DateTime.now().millisecondsSinceEpoch}";
      final payment = PaymentModel(
        paymentId: paymentId,
        bookingId: _pendingBooking!.bookingId,
        userId: authState!.uid,
        providerId: _pendingBooking!.providerId,
        amount: _pendingBooking!.serviceFee,
        razorpayPaymentId: razorpayPaymentId,
        paymentStatus: "Paid",
        paidAt: DateTime.now(),
      );

      await db.createPayment(payment);

      setState(() => _isProcessing = false);
      _pendingBooking = null;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Payment successful! Booking confirmed."),
            backgroundColor: Colors.green,
          ),
        );
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Navigator.pop(context);
          }
        });
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      _pendingBooking = null;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error completing booking: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _initiatePayment() async {
    if (_selectedTimeSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a time slot")),
      );
      return;
    }

    final authState = ref.read(authStateProvider).value;

    if (authState == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You must be logged in to book")),
      );
      return;
    }

    // Get user and provider details for payment
    final db = ref.read(databaseServiceProvider);
    final user = await db.getUser(authState.uid);

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not retrieve user details")),
      );
      return;
    }

    // Determine booking location
    String finalLocation = "";
    if (_fetchedLocationCoordinates != null) {
      finalLocation =
          "$_fetchedLocationCoordinates | Address: ${_fetchedLocationAddress ?? ''}";
    } else {
      finalLocation = "Manual Address";
    }

    // Construct optional manual address object if fields are filled
    Map<String, dynamic>? manualAddrMap;
    if (_houseNoController.text.isNotEmpty ||
        _streetController.text.isNotEmpty ||
        _areaController.text.isNotEmpty ||
        _cityController.text.isNotEmpty ||
        _pincodeController.text.isNotEmpty) {
      manualAddrMap = {
        'houseNumber': _houseNoController.text.trim(),
        'street': _streetController.text.trim(),
        'area': _areaController.text.trim(),
        'city': _cityController.text.trim(),
        'pincode': _pincodeController.text.trim(),
      };
    }

    // Create pending booking
    final bookingId = "BK-${DateTime.now().millisecondsSinceEpoch}";
    _pendingBooking = BookingModel(
      bookingId: bookingId,
      userId: authState.uid,
      providerId: widget.provider.uid,
      serviceName: widget.provider.serviceCategory,
      bookingDate: _selectedDate,
      selectedTimeSlot: _selectedTimeSlot!,
      serviceFee: widget.provider.fee,
      bookingLocation: finalLocation,
      manualAddress: manualAddrMap,
      bookingStatus: "Pending",
      paymentStatus: "Unpaid",
      createdAt: DateTime.now(),
    );

    // Initiate Razorpay payment
    setState(() => _isProcessing = true);

    _razorpayService.openCheckout(
      amount: widget.provider.fee,
      name: widget.provider.name,
      description: "${widget.provider.serviceCategory} Service",
      contact: user.phone,
      email: user.email,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: const PremiumAppBar(title: "Book Appointment"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Provider Info Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundImage: NetworkImage(widget.provider.image),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.provider.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            widget.provider.serviceCategory,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Experience: ${widget.provider.experience}",
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      "₹${widget.provider.fee}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Date Picker Card
            const Text(
              "Select Date",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 30)),
                );
                if (picked != null) {
                  setState(() => _selectedDate = picked);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "${_selectedDate.toLocal()}".split(' ')[0],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Icon(Icons.calendar_month, color: AppColors.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Available Time Slots
            const Text(
              "Select Time Slot",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.2,
              ),
              itemCount: _timeSlots.length,
              itemBuilder: (context, index) {
                final slot = _timeSlots[index];
                final isSelected = _selectedTimeSlot == slot;
                return ChoiceChip(
                  label: Text(
                    slot,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.black87),
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  onSelected: (val) {
                    setState(() => _selectedTimeSlot = val ? slot : null);
                  },
                );
              },
            ),
            const SizedBox(height: 28),

            // Service Location Card
            const Text(
              "Service Location",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(double.infinity, 48),
                        elevation: 0,
                      ),
                      onPressed: _fetchingLocation
                          ? null
                          : _fetchCurrentLocation,
                      icon: _fetchingLocation
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: const Text(
                        "Use Current Location",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (_fetchedLocationCoordinates != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.gps_fixed,
                            color: Colors.green,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Coordinates: $_fetchedLocationCoordinates",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_fetchedLocationAddress != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          "Address: $_fetchedLocationAddress",
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                    const Divider(height: 32),
                    const Text(
                      "Optionally enter manual address:",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _houseNoController,
                            decoration: const InputDecoration(
                              labelText: "House No",
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _streetController,
                            decoration: const InputDecoration(
                              labelText: "Street",
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _areaController,
                      decoration: const InputDecoration(
                        labelText: "Area / Locality",
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _cityController,
                            decoration: const InputDecoration(
                              labelText: "City",
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _pincodeController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: "Pincode",
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),

            // Confirm Booking Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isProcessing ? null : _initiatePayment,
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      "Proceed to Payment",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
