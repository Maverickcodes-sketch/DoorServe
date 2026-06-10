import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- USER OPERATIONS ---
  Future<void> saveUser(UserModel user) async {
    try {
      await _db.collection('users').doc(user.uid).set(user.toMap());
    } catch (e) {
      debugPrint("Error saving user: $e");
      rethrow;
    }
  }

  Future<UserModel?> getUser(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!);
      }
    } catch (e) {
      debugPrint("Error getting user: $e");
    }
    return null;
  }

  Stream<UserModel?> streamUser(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!);
      }
      return null;
    });
  }

  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    try {
      await _db.collection('users').doc(uid).update(data);
    } catch (e) {
      debugPrint("Error updating user profile: $e");
    }
  }

  // --- PROVIDER OPERATIONS ---
  Future<void> saveProvider(ProviderModel provider) async {
    try {
      await _db.collection('providers').doc(provider.uid).set(provider.toMap());
    } catch (e) {
      debugPrint("Error saving provider: $e");
      rethrow;
    }
  }

  Future<ProviderModel?> getProvider(String uid) async {
    try {
      final doc = await _db.collection('providers').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return ProviderModel.fromMap(doc.data()!);
      }
    } catch (e) {
      debugPrint("Error getting provider: $e");
    }
    return null;
  }

  Stream<ProviderModel?> streamProvider(String uid) {
    return _db.collection('providers').doc(uid).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return ProviderModel.fromMap(doc.data()!);
      }
      return null;
    });
  }

  Future<void> updateProviderProfile(
    String uid,
    Map<String, dynamic> data,
  ) async {
    try {
      await _db.collection('providers').doc(uid).update(data);
    } catch (e) {
      debugPrint("Error updating provider profile: $e");
    }
  }

  Stream<List<ProviderModel>> streamProviders() {
    return _db.collection('providers').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => ProviderModel.fromMap(doc.data()))
          .toList();
    });
  }

  Stream<List<ProviderModel>> streamProvidersByCategory(String category) {
    return _db
        .collection('providers')
        .where('serviceCategory', isEqualTo: category)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => ProviderModel.fromMap(doc.data()))
              .toList();
        });
  }

  Future<void> addReview(String providerId, Review review) async {
    try {
      await _db
          .collection('providers')
          .doc(providerId)
          .collection('reviews')
          .add(review.toMap());

      // Update provider rating dynamically based on review average
      final reviewsSnap = await _db
          .collection('providers')
          .doc(providerId)
          .collection('reviews')
          .get();
      if (reviewsSnap.docs.isNotEmpty) {
        double total = 0;
        for (var doc in reviewsSnap.docs) {
          total += (doc.data()['rating'] ?? 0.0).toDouble();
        }
        double avg = total / reviewsSnap.docs.length;
        await _db.collection('providers').doc(providerId).update({
          'rating': avg,
        });
      }
    } catch (e) {
      debugPrint("Error adding review: $e");
    }
  }

  Stream<List<Review>> streamReviews(String providerId) {
    return _db
        .collection('providers')
        .doc(providerId)
        .collection('reviews')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Review.fromMap(doc.data()))
              .toList();
        });
  }

  // --- BOOKING OPERATIONS ---
  Future<void> createBooking(BookingModel booking) async {
    try {
      await _db
          .collection('bookings')
          .doc(booking.bookingId)
          .set(booking.toMap());

      // Send notification to provider about new booking request
      final user = await getUser(booking.userId);
      final notification = NotificationModel(
        receiverId: booking.providerId,
        title: "New Booking Request",
        body:
            "${user?.name ?? 'A customer'} requested a ${booking.serviceName} booking on ${booking.selectedTimeSlot}.",
        type: "new_booking",
        readStatus: false,
        createdAt: DateTime.now(),
      );
      await createNotification(notification);
    } catch (e) {
      debugPrint("Error creating booking: $e");
      rethrow;
    }
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    try {
      final bookingSnap = await _db.collection('bookings').doc(bookingId).get();
      if (!bookingSnap.exists) return;
      final booking = BookingModel.fromMap(bookingSnap.data()!);

      await _db.collection('bookings').doc(bookingId).update({
        'bookingStatus': status,
      });

      String title = "";
      String body = "";
      String receiverId = "";
      String type = "";

      if (status == "Accepted") {
        title = "Booking Accepted!";
        body =
            "Your booking request for ${booking.serviceName} has been accepted. You can make your payment now.";
        receiverId = booking.userId;
        type = "booking_accepted";
      } else if (status == "Rejected") {
        title = "Booking Rejected";
        body =
            "We are sorry, your booking request for ${booking.serviceName} has been rejected.";
        receiverId = booking.userId;
        type = "booking_rejected";
      } else if (status == "Cancelled") {
        title = "Booking Cancelled";
        body =
            "Booking request for ${booking.serviceName} has been cancelled by the customer.";
        receiverId = booking.providerId;
        type = "booking_cancelled";
      } else if (status == "Completed") {
        title = "Service Completed";
        body =
            "The service provider marked your ${booking.serviceName} service as completed.";
        receiverId = booking.userId;
        type = "service_completed";

        // Increment provider's total bookings completed
        final provSnap = await _db
            .collection('providers')
            .doc(booking.providerId)
            .get();
        if (provSnap.exists) {
          int currentTotal = provSnap.data()?['totalBookings'] ?? 0;
          await _db.collection('providers').doc(booking.providerId).update({
            'totalBookings': currentTotal + 1,
          });
        }
      }

      if (receiverId.isNotEmpty) {
        final notification = NotificationModel(
          receiverId: receiverId,
          title: title,
          body: body,
          type: type,
          readStatus: false,
          createdAt: DateTime.now(),
        );
        await createNotification(notification);
      }
    } catch (e) {
      debugPrint("Error updating booking status: $e");
    }
  }

  Stream<List<BookingModel>> streamUserBookings(String userId) {
    return _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final bookings = snapshot.docs
              .map((doc) => BookingModel.fromMap(doc.data()))
              .toList();
          bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return bookings;
        });
  }

  Stream<List<BookingModel>> streamProviderBookings(String providerId) {
    return _db
        .collection('bookings')
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map((snapshot) {
          final bookings = snapshot.docs
              .map((doc) => BookingModel.fromMap(doc.data()))
              .toList();
          bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return bookings;
        });
  }

  // --- PAYMENT OPERATIONS ---
  Future<void> createPayment(PaymentModel payment) async {
    try {
      await _db
          .collection('payments')
          .doc(payment.paymentId)
          .set(payment.toMap());
      await _db.collection('bookings').doc(payment.bookingId).update({
        'paymentStatus': 'Paid',
      });

      final user = await getUser(payment.userId);
      final provider = await getProvider(payment.providerId);

      // Send notification to provider about successful payment
      final providerNotification = NotificationModel(
        receiverId: payment.providerId,
        title: "Payment Received",
        body:
            "Payment of ₹${payment.amount} from ${user?.name ?? 'customer'} received successfully.",
        type: "payment_successful",
        readStatus: false,
        createdAt: DateTime.now(),
      );
      await createNotification(providerNotification);

      // Send notification to user that provider will arrive soon
      final userNotification = NotificationModel(
        receiverId: payment.userId,
        title: "Service Provider Arriving Soon",
        body:
            "Your service provider ${provider?.name ?? 'will'} be arriving soon after payment confirmation.",
        type: "service_arriving",
        readStatus: false,
        createdAt: DateTime.now(),
      );
      await createNotification(userNotification);
    } catch (e) {
      debugPrint("Error creating payment record: $e");
      rethrow;
    }
  }

  Stream<List<PaymentModel>> streamUserPayments(String userId) {
    return _db
        .collection('payments')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => PaymentModel.fromMap(doc.data()))
              .toList();
        });
  }

  Stream<List<PaymentModel>> streamProviderEarnings(String providerId) {
    return _db
        .collection('payments')
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => PaymentModel.fromMap(doc.data()))
              .toList();
        });
  }

  // --- NOTIFICATION OPERATIONS ---
  Future<void> createNotification(NotificationModel notification) async {
    try {
      await _db.collection('notifications').add(notification.toMap());
    } catch (e) {
      debugPrint("Error creating notification: $e");
    }
  }

  Stream<List<NotificationModel>> streamNotifications(String receiverId) {
    return _db
        .collection('notifications')
        .where('receiverId', isEqualTo: receiverId)
        .snapshots()
        .map((snapshot) {
          final notifs = snapshot.docs
              .map((doc) => NotificationModel.fromMap(doc.data()))
              .toList();
          notifs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return notifs;
        });
  }

  Future<void> markNotificationsAsRead(String receiverId) async {
    try {
      final snap = await _db
          .collection('notifications')
          .where('receiverId', isEqualTo: receiverId)
          .where('readStatus', isEqualTo: false)
          .get();

      final batch = _db.batch();
      for (var doc in snap.docs) {
        batch.update(doc.reference, {'readStatus': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint("Error marking notifications as read: $e");
    }
  }
}
