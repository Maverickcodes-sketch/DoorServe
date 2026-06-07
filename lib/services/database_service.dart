import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Example: Fetch providers from Firestore
  Future<List<ProviderModel>> getProviders() async {
    try {
      final snapshot = await _db.collection('providers').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return ProviderModel(
          name: data['name'] ?? '',
          image: data['image'] ?? '',
          rating: (data['rating'] ?? 0.0).toDouble(),
          isAvailable: data['isAvailable'] ?? false,
          service: data['service'] ?? '',
          experience: data['experience'] ?? '',
          jobsCompleted: data['jobsCompleted'] ?? 0,
          description: data['description'] ?? '',
        );
      }).toList();
    } catch (e) {
      debugPrint("Error fetching providers: $e");
      return [];
    }
  }

  // Example: Add a review to Firestore
  Future<void> addReview(String providerId, Review review) async {
    try {
      await _db.collection('providers').doc(providerId).collection('reviews').add({
        'userName': review.userName,
        'comment': review.comment,
        'rating': review.rating,
        'date': review.date.toIso8601String(),
      });
    } catch (e) {
      debugPrint("Error adding review: $e");
    }
  }
}
