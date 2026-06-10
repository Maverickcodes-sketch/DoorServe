import 'package:cloud_firestore/cloud_firestore.dart';

class Service {
  final String name;
  final String image;
  Service(this.name, this.image);
}

class Review {
  final String userName;
  final String comment;
  final double rating;
  final DateTime date;
  Review({required this.userName, required this.comment, required this.rating, required this.date});

  Map<String, dynamic> toMap() {
    return {
      'userName': userName,
      'comment': comment,
      'rating': rating,
      'date': date.toIso8601String(),
    };
  }

  factory Review.fromMap(Map<String, dynamic> map) {
    return Review(
      userName: map['userName'] ?? '',
      comment: map['comment'] ?? '',
      rating: (map['rating'] ?? 0.0).toDouble(),
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
    );
  }
}

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String profileImage;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.profileImage,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'profileImage': profileImage,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      profileImage: map['profileImage'] ?? 'https://randomuser.me/api/portraits/lego/1.jpg',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class ProviderModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String serviceCategory;
  final int experienceYears;
  final double fee;
  final String location;
  final String description;
  final String profileImage;
  final double rating;
  final int totalBookings;
  final bool availabilityStatus;
  final DateTime createdAt;

  ProviderModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.serviceCategory,
    required this.experienceYears,
    required this.fee,
    required this.location,
    required this.description,
    required this.profileImage,
    required this.rating,
    required this.totalBookings,
    required this.availabilityStatus,
    required this.createdAt,
  });

  // Compatibility getters for existing UI code
  String get service => serviceCategory;
  String get experience => "$experienceYears years";
  int get jobsCompleted => totalBookings;
  String get image => profileImage.isNotEmpty ? profileImage : 'https://randomuser.me/api/portraits/lego/2.jpg';
  bool get isAvailable => availabilityStatus;

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'serviceCategory': serviceCategory,
      'experienceYears': experienceYears,
      'fee': fee,
      'location': location,
      'description': description,
      'profileImage': profileImage,
      'rating': rating,
      'totalBookings': totalBookings,
      'availabilityStatus': availabilityStatus,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ProviderModel.fromMap(Map<String, dynamic> map) {
    return ProviderModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      serviceCategory: map['serviceCategory'] ?? '',
      experienceYears: (map['experienceYears'] ?? 0) is int ? (map['experienceYears'] ?? 0) : int.parse(map['experienceYears'].toString()),
      fee: (map['fee'] ?? 0.0).toDouble(),
      location: map['location'] ?? '',
      description: map['description'] ?? '',
      profileImage: map['profileImage'] ?? '',
      rating: (map['rating'] ?? 4.5).toDouble(),
      totalBookings: map['totalBookings'] ?? 0,
      availabilityStatus: map['availabilityStatus'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class BookingModel {
  final String bookingId;
  final String userId;
  final String providerId;
  final String serviceName;
  final DateTime bookingDate;
  final String selectedTimeSlot;
  final double serviceFee;
  final String bookingLocation;
  final Map<String, dynamic>? manualAddress;
  final String bookingStatus; // Pending, Accepted, Rejected, Cancelled, Completed
  final String paymentStatus; // Unpaid, Paid
  final DateTime createdAt;

  BookingModel({
    required this.bookingId,
    required this.userId,
    required this.providerId,
    required this.serviceName,
    required this.bookingDate,
    required this.selectedTimeSlot,
    required this.serviceFee,
    required this.bookingLocation,
    this.manualAddress,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'bookingId': bookingId,
      'userId': userId,
      'providerId': providerId,
      'serviceName': serviceName,
      'bookingDate': Timestamp.fromDate(bookingDate),
      'selectedTimeSlot': selectedTimeSlot,
      'serviceFee': serviceFee,
      'bookingLocation': bookingLocation,
      'manualAddress': manualAddress,
      'bookingStatus': bookingStatus,
      'paymentStatus': paymentStatus,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory BookingModel.fromMap(Map<String, dynamic> map) {
    return BookingModel(
      bookingId: map['bookingId'] ?? '',
      userId: map['userId'] ?? '',
      providerId: map['providerId'] ?? '',
      serviceName: map['serviceName'] ?? '',
      bookingDate: (map['bookingDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      selectedTimeSlot: map['selectedTimeSlot'] ?? '',
      serviceFee: (map['serviceFee'] ?? 0.0).toDouble(),
      bookingLocation: map['bookingLocation'] ?? '',
      manualAddress: map['manualAddress'] as Map<String, dynamic>?,
      bookingStatus: map['bookingStatus'] ?? 'Pending',
      paymentStatus: map['paymentStatus'] ?? 'Unpaid',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class PaymentModel {
  final String paymentId;
  final String bookingId;
  final String userId;
  final String providerId;
  final double amount;
  final String razorpayPaymentId;
  final String paymentStatus;
  final DateTime paidAt;

  PaymentModel({
    required this.paymentId,
    required this.bookingId,
    required this.userId,
    required this.providerId,
    required this.amount,
    required this.razorpayPaymentId,
    required this.paymentStatus,
    required this.paidAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'paymentId': paymentId,
      'bookingId': bookingId,
      'userId': userId,
      'providerId': providerId,
      'amount': amount,
      'razorpayPaymentId': razorpayPaymentId,
      'paymentStatus': paymentStatus,
      'paidAt': Timestamp.fromDate(paidAt),
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      paymentId: map['paymentId'] ?? '',
      bookingId: map['bookingId'] ?? '',
      userId: map['userId'] ?? '',
      providerId: map['providerId'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      razorpayPaymentId: map['razorpayPaymentId'] ?? '',
      paymentStatus: map['paymentStatus'] ?? '',
      paidAt: (map['paidAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class NotificationModel {
  final String receiverId;
  final String title;
  final String body;
  final String type;
  final bool readStatus;
  final DateTime createdAt;

  NotificationModel({
    required this.receiverId,
    required this.title,
    required this.body,
    required this.type,
    required this.readStatus,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'receiverId': receiverId,
      'title': title,
      'body': body,
      'type': type,
      'readStatus': readStatus,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      receiverId: map['receiverId'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      type: map['type'] ?? '',
      readStatus: map['readStatus'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
