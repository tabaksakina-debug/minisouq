import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class Review extends Equatable {
  const Review({
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  final String userId;
  final String userName;

  /// Note de 1 à 5.
  final int rating;
  final String comment;
  final DateTime? createdAt;

  factory Review.fromMap(Map<String, dynamic> d) => Review(
        userId: (d['userId'] ?? '') as String,
        userName: (d['userName'] ?? 'Client') as String,
        rating: (d['rating'] as num?)?.toInt() ?? 0,
        comment: (d['comment'] ?? '') as String,
        createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      );

  @override
  List<Object?> get props => [userId, userName, rating, comment, createdAt];
}

class RatingStats extends Equatable {
  const RatingStats(this.avg, this.count);
  final double avg;
  final int count;

  @override
  List<Object?> get props => [avg, count];
}

/// Calcule la nouvelle moyenne d'un produit quand un client donne (ou
/// modifie) son avis. [oldRating] est null pour un premier avis.
/// Fonction pure : testable sans Firebase.
RatingStats applyReview({
  required double avg,
  required int count,
  int? oldRating,
  required int newRating,
}) {
  var sum = avg * count;
  var n = count;
  if (oldRating == null) {
    sum += newRating;
    n += 1;
  } else {
    sum += newRating - oldRating;
  }
  if (n <= 0) return const RatingStats(0, 0);
  final rounded = (sum / n * 100).round() / 100;
  return RatingStats(rounded, n);
}
