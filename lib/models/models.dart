class Service {
  final String name;
  final String image;
  Service(this.name, this.image);
}

class ProviderModel {
  final String name;
  final String image;
  final double rating;
  final bool isAvailable;
  final String service;
  final String experience;
  final int jobsCompleted;
  final String description;

  ProviderModel({
    required this.name,
    required this.image,
    required this.rating,
    required this.isAvailable,
    required this.service,
    this.experience = "5 years",
    this.jobsCompleted = 120,
    this.description = "Highly skilled professional with a commitment to quality and customer satisfaction.",
  });
}

class Review {
  final String userName;
  final String comment;
  final double rating;
  final DateTime date;
  Review({required this.userName, required this.comment, required this.rating, required this.date});
}
