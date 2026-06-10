import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';

/// SERVICES
final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final databaseServiceProvider = Provider<DatabaseService>((ref) => DatabaseService());

/// AUTH STATE PROVIDER
final authStateProvider = StreamProvider((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.userChanges;
});

/// ROLE PROVIDER
final userRoleProvider = FutureProvider<String?>((ref) async {
  final authState = ref.watch(authStateProvider).value;
  if (authState == null) return null;
  final authService = ref.read(authServiceProvider);
  return await authService.getUserRole(authState.uid);
});

/// USER PROFILE PROVIDER
final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final authState = ref.watch(authStateProvider).value;
  if (authState == null) return Stream.value(null);
  
  final dbService = ref.watch(databaseServiceProvider);
  return dbService.streamUser(authState.uid);
});

/// PROVIDER PROFILE PROVIDER
final currentProviderProfileProvider = StreamProvider<ProviderModel?>((ref) {
  final authState = ref.watch(authStateProvider).value;
  if (authState == null) return Stream.value(null);
  
  final dbService = ref.watch(databaseServiceProvider);
  return dbService.streamProvider(authState.uid);
});

/// DYNAMIC PROVIDERS PROVIDER (from Firestore)
final dynamicProvidersProvider = StreamProvider<List<ProviderModel>>((ref) {
  final db = ref.watch(databaseServiceProvider);
  return db.streamProviders();
});

/// USER BOOKINGS PROVIDER
final userBookingsProvider = StreamProvider<List<BookingModel>>((ref) {
  final authState = ref.watch(authStateProvider).value;
  if (authState == null) return Stream.value([]);
  
  final db = ref.watch(databaseServiceProvider);
  return db.streamUserBookings(authState.uid);
});

/// PROVIDER BOOKINGS PROVIDER
final providerBookingsProvider = StreamProvider<List<BookingModel>>((ref) {
  final authState = ref.watch(authStateProvider).value;
  if (authState == null) return Stream.value([]);
  
  final db = ref.watch(databaseServiceProvider);
  return db.streamProviderBookings(authState.uid);
});

/// NOTIFICATIONS PROVIDER
final notificationsProvider = StreamProvider<List<NotificationModel>>((ref) {
  final authState = ref.watch(authStateProvider).value;
  if (authState == null) return Stream.value([]);
  
  final db = ref.watch(databaseServiceProvider);
  return db.streamNotifications(authState.uid);
});

/// REVIEWS PROVIDER
final providerReviewsProvider = StreamProvider.family<List<Review>, String>((ref, providerId) {
  final db = ref.watch(databaseServiceProvider);
  return db.streamReviews(providerId);
});

/// STATE PROVIDERS
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final searchProvider = StateProvider<String>((ref) => "");
final favoritesProvider = StateProvider<Set<String>>((ref) => {});
final providerTabProvider = StateProvider<int>((ref) => 0);

/// STATIC SERVICES/CATEGORIES DATA
final services = [
  Service("Plumber", "https://images.unsplash.com/photo-1581578731548-c64695cc6952?w=200&h=200&fit=crop"),
  Service("Electrician", "https://images.unsplash.com/photo-1621905251918-48416bd8575a?w=200&h=200&fit=crop"),
  Service("Tutor", "https://images.unsplash.com/photo-1588072432836-e10032774350?w=200&h=200&fit=crop"),
  Service("Carpenter", "https://images.unsplash.com/photo-1503387762-592deb58ef4e?w=200&h=200&fit=crop"),
  Service("Painter", "https://images.unsplash.com/photo-1562259949-e8e7689d7828?w=200&h=200&fit=crop"),
  Service("Mechanic", "https://images.unsplash.com/photo-1515923256482-1c04580b477c?w=200&h=200&fit=crop"),
  Service("House Cleaning", "https://plus.unsplash.com/premium_photo-1663011218145-c1d0c3ba3542?w=200&h=200&fit=crop"),
  Service("AC Repair", "https://images.unsplash.com/photo-1604328698692-f76ea9498e76?w=200&h=200&fit=crop"),
  Service("Salon", "https://images.unsplash.com/photo-1522335789203-aabd1fc54bc9?w=200&h=200&fit=crop"),
  Service("Gardener", "https://images.unsplash.com/photo-1637531347055-4fa8aa80c111?w=200&h=200&fit=crop"),
  Service("Laptop Repair", "https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=200&h=200&fit=crop"),
  Service("Packers & Movers", "https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=200&h=200&fit=crop"),
];
