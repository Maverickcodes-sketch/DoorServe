import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/auth_service.dart';

/// SERVICES
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

/// STATE PROVIDERS
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final searchProvider = StateProvider<String>((ref) => "");
final favoritesProvider = StateProvider<Set<String>>((ref) => {});
final providerTabProvider = StateProvider<int>((ref) => 0);
final reviewsProvider = StateProvider.family<List<Review>, String>((ref, providerName) => [
  Review(userName: "John Doe", comment: "Exceptional service, arrived on time and fixed everything.", rating: 5.0, date: DateTime.now().subtract(const Duration(days: 2))),
  Review(userName: "Jane Smith", comment: "Very professional and clean work.", rating: 4.5, date: DateTime.now().subtract(const Duration(days: 5))),
]);

/// DUMMY DATA
final services = [
  Service("Plumber", "https://images.unsplash.com/photo-1581578731548-c64695cc6952?w=200&h=200&fit=crop"),
  Service("Electrician", "https://images.unsplash.com/photo-1621905251918-48416bd8575a?w=200&h=200&fit=crop"),
  Service("Tutor", "https://images.unsplash.com/photo-1588072432836-e10032774350?w=200&h=200&fit=crop"),

  Service("Carpenter", "https://images.unsplash.com/photo-1503387762-592deb58ef4e?w=200&h=200&fit=crop"),
  Service("Painter", "https://images.unsplash.com/photo-1562259949-e8e7689d7828?w=200&h=200&fit=crop"),
  Service("Mechanic", "https://images.unsplash.com/photo-1515923256482-1c04580b477c?w=200&h=200&fit=crop"),

  Service("House Cleaning", "https://plus.unsplash.com/premium_photo-1663011218145-c1d0c3ba3542?w=1000&auto=format&fit=crop&q=60&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8MXx8Y2xlYW5pbmd8ZW58MHx8MHx8fDA%3D"),
  Service("AC Repair", "https://images.unsplash.com/photo-1604328698692-f76ea9498e76?w=200&h=200&fit=crop"),
  Service("Salon", "https://images.unsplash.com/photo-1522335789203-aabd1fc54bc9?w=200&h=200&fit=crop"),
  Service("Gardener", "https://images.unsplash.com/photo-1637531347055-4fa8aa80c111?q=80&w=1170&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"),

  Service("Laptop Repair", "https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=200&h=200&fit=crop"),
  Service("Packers & Movers", "https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=200&h=200&fit=crop"),
];


final providers = [
  // Plumber
  ProviderModel(name: "Ravi Kumar", image: "https://randomuser.me/api/portraits/men/1.jpg", rating: 4.5, isAvailable: true, service: "Plumber"),
  ProviderModel(name: "Amit Sharma", image: "https://randomuser.me/api/portraits/men/2.jpg", rating: 4.0, isAvailable: false, service: "Plumber"),

  // Electrician
  ProviderModel(name: "Suresh Yadav", image: "https://randomuser.me/api/portraits/men/3.jpg", rating: 4.3, isAvailable: true, service: "Electrician"),
  ProviderModel(name: "Deepak Verma", image: "https://randomuser.me/api/portraits/men/4.jpg", rating: 4.1, isAvailable: true, service: "Electrician"),

  // Tutor
  ProviderModel(name: "Neha Singh", image: "https://randomuser.me/api/portraits/women/5.jpg", rating: 4.8, isAvailable: true, service: "Tutor"),
  ProviderModel(name: "Pooja Gupta", image: "https://randomuser.me/api/portraits/women/6.jpg", rating: 4.6, isAvailable: false, service: "Tutor"),

  // Carpenter
  ProviderModel(name: "Ramesh Patel", image: "https://randomuser.me/api/portraits/men/7.jpg", rating: 4.2, isAvailable: true, service: "Carpenter"),
  ProviderModel(name: "Mahesh Chauhan", image: "https://randomuser.me/api/portraits/men/8.jpg", rating: 4.0, isAvailable: false, service: "Carpenter"),

  // Painter
  ProviderModel(name: "Arjun Mehta", image: "https://randomuser.me/api/portraits/men/9.jpg", rating: 4.4, isAvailable: true, service: "Painter"),
  ProviderModel(name: "Karan Malhotra", image: "https://randomuser.me/api/portraits/men/10.jpg", rating: 4.2, isAvailable: true, service: "Painter"),

  // Mechanic
  ProviderModel(name: "Vikram Singh", image: "https://randomuser.me/api/portraits/men/11.jpg", rating: 4.3, isAvailable: true, service: "Mechanic"),
  ProviderModel(name: "Rahul Das", image: "https://randomuser.me/api/portraits/men/12.jpg", rating: 4.1, isAvailable: false, service: "Mechanic"),

  // House Cleaning
  ProviderModel(name: "Sunita Devi", image: "https://randomuser.me/api/portraits/women/13.jpg", rating: 4.7, isAvailable: true, service: "House Cleaning"),
  ProviderModel(name: "Rekha Sharma", image: "https://randomuser.me/api/portraits/women/14.jpg", rating: 4.5, isAvailable: true, service: "House Cleaning"),

  // AC Repair
  ProviderModel(name: "Imran Khan", image: "https://randomuser.me/api/portraits/men/15.jpg", rating: 4.4, isAvailable: true, service: "AC Repair"),
  ProviderModel(name: "Faizan Ali", image: "https://randomuser.me/api/portraits/men/16.jpg", rating: 4.2, isAvailable: false, service: "AC Repair"),

  // Salon
  ProviderModel(name: "Anjali Verma", image: "https://randomuser.me/api/portraits/women/17.jpg", rating: 4.9, isAvailable: true, service: "Salon"),
  ProviderModel(name: "Priya Kapoor", image: "https://randomuser.me/api/portraits/women/18.jpg", rating: 4.6, isAvailable: true, service: "Salon"),

  // Gardener
  ProviderModel(name: "Mohan Lal", image: "https://randomuser.me/api/portraits/men/19.jpg", rating: 4.3, isAvailable: true, service: "Gardener"),
  ProviderModel(name: "Hari Prasad", image: "https://randomuser.me/api/portraits/men/20.jpg", rating: 4.1, isAvailable: false, service: "Gardener"),

  // Laptop Repair
  ProviderModel(name: "Rohit Jain", image: "https://randomuser.me/api/portraits/men/21.jpg", rating: 4.5, isAvailable: true, service: "Laptop Repair"),
  ProviderModel(name: "Aditya Saxena", image: "https://randomuser.me/api/portraits/men/22.jpg", rating: 4.3, isAvailable: true, service: "Laptop Repair"),

  // Packers & Movers
  ProviderModel(name: "Manoj Tiwari", image: "https://randomuser.me/api/portraits/men/23.jpg", rating: 4.2, isAvailable: true, service: "Packers & Movers"),
  ProviderModel(name: "Sanjay Gupta", image: "https://randomuser.me/api/portraits/men/24.jpg", rating: 4.0, isAvailable: false, service: "Packers & Movers"),
];
